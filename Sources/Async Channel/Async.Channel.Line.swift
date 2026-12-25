#if Deque
    #if !hasFeature(Embedded)

        public import Async_Waiter
        public import Buffer_Ring
        public import Lock
        public import Memory
        public import Ownership
        public import Queue
        public import Storage

        extension Async.Channel where Element: ~Copyable {

            @usableFromInline
            final class Line: Sendable {
                // SAFETY: offer is synchronous, a dropped end leaves in its deinit, and a cancellation handler takes a waiting task out, so an actor cannot hold the channel; the values and the waiting tasks change together, which an atomic cannot do.
                @usableFromInline
                let state: Lock<State>

                @usableFromInline
                let size: (@Sendable (borrowing Element) -> Cardinal)?

                @inlinable
                init(limit: Limit, size: (@Sendable (borrowing Element) -> Cardinal)? = nil) {
                    self.size = size
                    self.state = Lock(State(limit: limit, isMeasured: size != nil))
                }
            }
        }

        extension Async.Channel.Line where Element: ~Copyable {

            @inlinable
            func measure(_ element: borrowing Element) -> UInt {
                guard let size else { return 1 }
                return UInt(size(element))
            }

            @inlinable
            func join() { state.withLock { $0.senders += 1 } }

            @inlinable
            func leave(_ end: Async.Channel<Element, Failure>.End) {
                let wakes = state.withLock { $0.leave(end) }
                wakes.run()
            }

            @inlinable
            func abandon() {
                var left = state.withLock { $0.abandon() }
                left.waiting.drain { $0.continuation.resume(returning: .closed) }
                for watch in left.watches { watch.fire(.closed) }
            }
        }

        extension Async.Channel.Line where Element: ~Copyable {

            @inlinable
            func offer(_ element: consuming sending Element) -> sending Async.Channel<Element, Failure>.Sent {
                let size = measure(element)
                var element: Element? = consume element
                let answer = unsafe state.unchecked { $0.admit(&element, size: size) }
                switch consume answer {
                case .admitted(let wakes):
                    wakes.run()
                    return .sent

                case .refused(let refusal):
                    guard let element = element.take() else { return .sent }
                    // SAFETY: the element came in as sending, and the line did not keep it.
                    nonisolated(unsafe) let held = element
                    return unsafe .refused(held, refusal)
                }
            }

            @inlinable
            func push(_ element: consuming sending Element) -> sending Async.Channel<Element, Failure>.Pushed {
                let size = measure(element)
                var element: Element? = consume element
                var wakes = Wakes()
                let room = unsafe state.unchecked { $0.force(&element, size: size, &wakes) }
                wakes.run()
                guard let room else {
                    guard let element = element.take() else { return .full }
                    // SAFETY: the element came in as sending, and the line did not keep it.
                    nonisolated(unsafe) let held = element
                    return unsafe .closed(held)
                }
                return room ? .ready : .full
            }

            @inlinable
            func watch(
                _ call: @escaping @Sendable (Async.Channel<Element, Failure>.Room) -> Void
            ) -> Async.Channel<Element, Failure>.Watch {
                let watch = Async.Channel<Element, Failure>.Watch(call)
                if let room = state.withLock({ $0.watch(watch) }) { watch.fire(room) }
                return watch
            }

            @inlinable
            func send(_ element: consuming sending Element) async -> sending Async.Channel<Element, Failure>.Sent {
                guard !Task.isCancelled else { return .refused(element, .cancelled) }
                switch offer(element) {
                case .sent: return .sent
                case .refused(let element, .full): return await wait(Ownership.Slot(element))
                case .refused(let element, let refusal): return .refused(element, refusal)
                }
            }

            @inlinable
            func wait(_ slot: Ownership.Slot<Element>) async -> sending Async.Channel<Element, Failure>.Sent {
                let flag = Async.Waiter.Flag()
                var size: UInt = 1
                if self.size != nil {
                    let element = slot.take(__unchecked: ())
                    size = measure(element)
                    slot.store(__unchecked: element)
                }
                let parcel = Parcel(slot: slot, size: size)
                let refusal = await withTaskCancellationHandler {
                    await withCheckedContinuation { (continuation: CheckedContinuation<Async.Channel<Element, Failure>.Refusal?, Never>) in
                        let answer = state.withLock { state in
                            state.wait(Async.Waiter.Entry(continuation: Async.Continuation(continuation), flag: flag, metadata: parcel))
                        }
                        switch consume answer {
                        case .waits: break
                        case .refused(let refusal): continuation.resume(returning: refusal)

                        case .admitted(let wakes):
                            wakes.run()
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

            @usableFromInline
            var isReady: Bool { state.withLock { $0.isReady } }

            @usableFromInline
            var isAwaited: Bool { state.withLock { $0.isAwaited } }

            @inlinable
            func poll() -> sending Element? {
                let step = state.withLock { $0.take() }
                switch consume step {
                case .element(let element, let wakes):
                    wakes.run()
                    return element

                case .end: return nil
                case .wait: return nil
                }
            }

            @inlinable
            func receive() async throws(Async.Channel<Element, Failure>.Interruption) -> sending Element? {
                guard !Task.isCancelled else { throw .cancelled }
                while true {
                    let step = state.withLock { $0.take() }
                    switch consume step {
                    case .element(let element, let wakes):
                        wakes.run()
                        return element

                    case .end(let end):
                        try close(end)
                        return nil

                    case .wait: if await wait() == .cancelled { throw .cancelled }
                    }
                }
            }

            @inlinable
            func close(
                _ end: Async.Channel<Element, Failure>.End
            ) throws(Async.Channel<Element, Failure>.Interruption) {
                switch end {
                case .finished: return
                case .cut: throw .cut
                case .failed(let failure): throw .failed(failure)
                }
            }

            @inlinable
            func wait() async -> Wake {
                await withTaskCancellationHandler {
                    await unsafe withUnsafeContinuation { (continuation: UnsafeContinuation<Wake, Never>) in
                        var wakes = Wakes()
                        let wake = state.withLock { state -> Wake? in
                            if Task.isCancelled { return .cancelled }
                            if state.isReady { return .look }
                            state.receiver = unsafe Async.Continuation.Unsafe(continuation)
                            state.signal(&wakes)
                            return nil
                        }
                        wakes.run()
                        if let wake { unsafe continuation.resume(returning: wake) }
                    }
                } onCancel: {
                    let receiver = state.withLock { $0.receiver.take() }
                    receiver?.resume(returning: .cancelled)
                }
            }

            @inlinable
            func share() async throws(Async.Channel<Element, Failure>.Interruption) -> sending Element? {
                guard !Task.isCancelled else { throw .cancelled }
                let step = state.withLock { $0.take() }
                switch consume step {
                case .element(let element, let wakes):
                    wakes.run()
                    return element

                case .end(let end):
                    try close(end)
                    return nil

                case .wait: break
                }
                let slot = Ownership.Slot<Element>()
                switch await deliver(into: slot) {
                case .element: return slot.take(__unchecked: ())
                case .cancelled: throw .cancelled

                case .end(let end):
                    try close(end)
                    return nil
                }
            }

            @inlinable
            func deliver(into slot: Ownership.Slot<Element>) async -> Delivery {
                let flag = Async.Waiter.Flag()
                return await withTaskCancellationHandler {
                    await withCheckedContinuation { (continuation: CheckedContinuation<Delivery, Never>) in
                        let answer = state.withLock { state in
                            state.ask(Async.Waiter.Entry(continuation: Async.Continuation(continuation), flag: flag, metadata: slot))
                        }
                        switch consume answer {
                        case .done(let delivery, let wakes):
                            wakes.run()
                            continuation.resume(returning: delivery)

                        case .waits(let wakes): wakes.run()
                        }
                    }
                } onCancel: {
                    flag.cancel()
                    var withdrawn = state.withLock { $0.withdrawn() }
                    withdrawn.drain { $0.entry.continuation.resume(returning: .cancelled) }
                }
            }
        }

    #endif
#endif
