#if Semaphore
    public import Async_Lifecycle
    internal import Lock
    public import Async
    internal import Async_Waiter
    internal import Buffer_Ring
    internal import Memory
    internal import Queue
    internal import Storage

    extension Async {

        public final class Semaphore: Sendable {
            // SAFETY: signal() is synchronous and a cancellation handler, which is synchronous, removes a waiter, so an actor cannot hold the permits; the count of permits and the queue of waiters change together, which an atomic cannot do.
            @usableFromInline
            let _state: Lock<State>

            public init(capacity: Cardinal) {
                self._state = Lock(State(capacity: Int(clamping: capacity)))
            }
        }
    }

    extension Async.Semaphore {

        public func shutdown() {
            let resumptions: Async.Waiter.Queue.Drain<Async.Waiter.Resumption>? = _state.withLock {
                state in

                guard state.lifecycle.shutdown.begin() else {
                    return nil
                }

                var pending = Async.Waiter.Queue.Drain<Async.Waiter.Resumption>()
                state.waiters.drain { entry in
                    pending.enqueue(entry.resumption(with: .failure(.shutdown)))
                }

                _ = state.lifecycle.shutdown.complete()

                return pending
            }

            if var toResume = consume resumptions {
                toResume.drain { $0.resume() }
            }
        }

        public var isShutdown: Bool {
            _state.withLock { !$0.lifecycle.isOpen }
        }
    }

    #if !hasFeature(Embedded)

        extension Async.Semaphore {

            nonisolated(nonsending)

                public func wait() async throws(Async.Semaphore.Error)
            {
                switch enter() {
                case .acquired: return
                case .shutdown: throw .shutdown
                case .suspend: try await suspendForPermit(Async.Waiter.Flag())
                }
            }

            nonisolated(nonsending)

                public func wait(
                    timeout: Duration,
                    clock: some Clock<Duration> = ContinuousClock()
                ) async throws(Async.Semaphore.Error)
            {
                switch enter() {
                case .acquired: return
                case .shutdown: throw .shutdown
                case .suspend: try await suspendForPermit(timeout: timeout, clock: clock)
                }
            }

            private func suspendForPermit(timeout: Duration, clock: some Clock<Duration>) async throws(Async.Semaphore.Error) {
                let flag = Async.Waiter.Flag()
                let timer = Task {
                    guard await Async.sleep(for: timeout, clock: clock), flag.timeout() else { return }
                    self.pumpWaiters()
                }
                defer { timer.cancel() }
                try await suspendForPermit(flag)
            }

            package func hold() async -> Bool {
                do throws(Async.Semaphore.Error) {
                    try await wait()
                    return true
                } catch {
                    return false
                }
            }

            private func enter() -> Action {
                _state.withLock { state in
                    guard state.lifecycle.isOpen else { return .shutdown }
                    guard state.isFree else { return .suspend }
                    state.acquire()
                    return .acquired
                }
            }

            func suspendForPermit(_ flag: Async.Waiter.Flag) async throws(Async.Semaphore.Error) {
                let outcome: Outcome = await withTaskCancellationHandler {
                    await withCheckedContinuation { continuation in
                        let ended = _state.withLock { state -> Outcome? in
                            if flag.isFlagged { return state.outcome(of: flag.reason) }
                            guard state.lifecycle.isOpen else { return .failure(.shutdown) }
                            guard !state.isFree else {
                                state.acquire()
                                return .success(())
                            }
                            state.waiters.enqueue(Async.Waiter.Entry<Outcome, Void>(continuation: Async.Continuation(continuation), flag: flag))
                            return nil
                        }
                        if let ended { continuation.resume(returning: ended) }
                    }
                } onCancel: {
                    if flag.cancel() { pumpWaiters() }
                }

                switch outcome {
                case .success: return
                case .failure(let error): throw error
                }
            }
        }

        extension Async.Semaphore {

            @usableFromInline
            func pumpWaiters() {

                var pending: Async.Waiter.Queue.Drain<Async.Waiter.Resumption> = _state.withLock {
                    state in
                    var flagged = Async.Waiter.Queue.Drain<
                        Async.Waiter.Queue.Flagged<Outcome, Void>
                    >()
                    state.waiters.reap(into: &flagged)

                    var resumptions = Async.Waiter.Queue.Drain<Async.Waiter.Resumption>()

                    while let flaggedEntry = flagged.dequeue() {
                        let resumption = flaggedEntry.resumption { state.outcome(of: $0) }
                        resumptions.enqueue(resumption)
                    }

                    return resumptions
                }

                pending.drain { $0.resume() }
            }
        }
    #endif

    #if !hasFeature(Embedded)

        public import Either

        extension Async.Semaphore {

            nonisolated(nonsending)
                public func permit<T: Sendable, E: Swift::Error>(
                    _ body: sending @escaping () async throws(E) -> sending T
                ) async throws(Either<Async.Semaphore.Error, E>) -> sending T
            {

                do throws(Async.Semaphore.Error) {
                    try await wait()
                } catch {
                    throw .left(error)
                }
                do throws(E) {
                    let result = try await body()
                    signal()
                    return result
                } catch {
                    signal()
                    throw .right(error)
                }
            }
        }
    #endif

    extension Async.Semaphore {

        public typealias Error = Async.Lifecycle.Error
    }
#endif
