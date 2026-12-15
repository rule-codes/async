#if Deque
    #if !hasFeature(Embedded)

        import Async_Waiter
        import Buffer_Ring
        import Lock
        import Memory
        import Ownership
        import Queue
        import Storage

        extension Async.Channel where Element: ~Copyable {

            final class Line: Sendable {
                // swift-linter:disable:next lock without reason
                // REASON: offer is synchronous, a dropped end leaves in its deinit, and a cancellation handler takes a waiting task out, so an actor cannot hold the channel; the values and the waiting tasks change together, which an atomic cannot do.
                let state: Lock<State>

                init(capacity: Cardinal?) { state = Lock(State(capacity: capacity)) }
            }
        }

        extension Async.Channel.Line where Element: ~Copyable {

            func join() { state.withLock { $0.senders += 1 } }

            func leave(_ end: Async.Channel<Element, Failure>.End) {
                let receiver = state.withLock { $0.leave(end) }
                receiver?.resume(returning: .look)
            }

            func abandon() {
                var left = unsafe state.withLockUnchecked { $0.abandon() }
                left.waiting.drain { $0.continuation.resume(returning: .closed) }
            }
        }

        extension Async.Channel.Line where Element: ~Copyable {

            func offer(_ element: consuming sending Element) -> sending Async.Channel<Element, Failure>.Sent {
                var element: Element? = consume element
                let answer = unsafe state.withLockUnchecked { $0.admit(&element) }
                switch consume answer {
                case .admitted(let receiver):
                    receiver?.resume(returning: .look)
                    return .sent

                case .refused(let refusal):
                    guard let element = element.take() else { return .sent }
                    // SAFETY: the element came in as sending, and the line did not keep it.
                    nonisolated(unsafe) let held = element
                    return unsafe .refused(held, refusal)
                }
            }

            func send(_ element: consuming sending Element) async -> sending Async.Channel<Element, Failure>.Sent {
                guard !Task.isCancelled else { return .refused(element, .cancelled) }
                switch offer(element) {
                case .sent: return .sent
                case .refused(let element, .full): return await wait(Ownership.Slot(element))
                case .refused(let element, let refusal): return .refused(element, refusal)
                }
            }

            func wait(_ slot: Ownership.Slot<Element>) async -> sending Async.Channel<Element, Failure>.Sent {
                let flag = Async.Waiter.Flag()
                let refusal = await withTaskCancellationHandler {
                    await withCheckedContinuation { (continuation: CheckedContinuation<Async.Channel<Element, Failure>.Refusal?, Never>) in
                        let answer = state.withLock { state in
                            state.wait(Async.Waiter.Entry(continuation: Async.Continuation(continuation), flag: flag, metadata: slot))
                        }
                        switch consume answer {
                        case .waits: break
                        case .refused(let refusal): continuation.resume(returning: refusal)

                        case .admitted(let receiver):
                            receiver?.resume(returning: .look)
                            continuation.resume(returning: nil)
                        }
                    }
                } onCancel: {
                    flag.cancel()
                    var cancelled = state.withLock { $0.cancelled() }
                    cancelled.drain { $0.entry.continuation.resume(returning: .cancelled) }
                }
                guard let refusal else { return .sent }
                return .refused(slot.take(__unchecked: ()), refusal)
            }
        }

        extension Async.Channel.Line where Element: ~Copyable {

            func poll() -> sending Element? {
                let step = unsafe state.withLockUnchecked { $0.take() }
                switch consume step {
                case .element(let element, let sender):
                    sender?.resume(returning: nil)
                    // SAFETY: the element came in as sending, and the line gives it up here, once.
                    nonisolated(unsafe) let given = element
                    return unsafe given

                case .end: return nil
                case .wait: return nil
                }
            }

            func receive() async throws(Async.Channel<Element, Failure>.Interruption) -> sending Element? {
                guard !Task.isCancelled else { throw .cancelled }
                while true {
                    let step = unsafe state.withLockUnchecked { $0.take() }
                    switch consume step {
                    case .element(let element, let sender):
                        sender?.resume(returning: nil)
                        // SAFETY: the element came in as sending, and the line gives it up here, once.
                        nonisolated(unsafe) let given = element
                        return unsafe given

                    case .end(.finished): return nil
                    case .end(.cut): throw .cut
                    case .end(.failed(let failure)): throw .failed(failure)
                    case .wait: if await wait() == .cancelled { throw .cancelled }
                    }
                }
            }

            func wait() async -> Wake {
                await withTaskCancellationHandler {
                    await unsafe withUnsafeContinuation { (continuation: UnsafeContinuation<Wake, Never>) in
                        let wake = state.withLock { state -> Wake? in
                            if Task.isCancelled { return .cancelled }
                            if state.isReady { return .look }
                            state.receiver = unsafe Async.Continuation.Unsafe(continuation)
                            return nil
                        }
                        if let wake { unsafe continuation.resume(returning: wake) }
                    }
                } onCancel: {
                    let receiver = state.withLock { $0.receiver.take() }
                    receiver?.resume(returning: .cancelled)
                }
            }
        }

    #endif
#endif
