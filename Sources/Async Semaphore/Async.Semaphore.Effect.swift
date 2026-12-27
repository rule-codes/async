#if Semaphore
    internal import Lock
    public import Async
    public import Async_Waiter
    internal import Buffer_Ring
    internal import Memory
    public import Queue
    internal import Storage

    extension Async.Semaphore {

        @usableFromInline
        enum Effect: ~Copyable, Sendable {

            case none

            case resume(
                Async.Waiter.Resumption,
                skipped: Async.Waiter.Queue.Drain<Async.Waiter.Resumption>
            )

            case skippedOnly(
                Async.Waiter.Queue.Drain<Async.Waiter.Resumption>
            )
        }

        public func signal() {
            let effect: Effect = _state.withLock { state in
                state.metrics.releases += 1
                state.metrics.outstanding -= 1

                guard !state.waiters.isEmpty else { return .none }

                var flagged = Async.Waiter.Queue.Drain<
                    Async.Waiter.Queue.Flagged<Outcome, Void>
                >()
                let eligible = state.waiters.pop(flagged: &flagged)

                var skipped = Async.Waiter.Queue.Drain<Async.Waiter.Resumption>()
                flagged.drain { flaggedEntry in
                    skipped.enqueue(flaggedEntry.resumption { state.outcome(of: $0) })
                }

                guard let entry = eligible else { return .skippedOnly(skipped) }

                state.acquire()
                let resumption = entry.resumption(with: .success(()))
                return .resume(resumption, skipped: skipped)
            }

            switch consume effect {
            case .none:
                return

            case .resume(let resumption, var skipped):
                skipped.drain { $0.resume() }
                resumption.resume()

            case .skippedOnly(var skipped):
                skipped.drain { $0.resume() }
            }
        }
    }

    extension Async.Semaphore {

        public var metrics: Metrics {
            _state.withLock { $0.measured }
        }
    }
#endif
