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

                guard !state.waiters.isEmpty else {
                    state.available += 1
                    return .none
                }

                var flagged = Async.Waiter.Queue.Drain<
                    Async.Waiter.Queue.Flagged<Outcome, Void>
                >()
                let eligible = state.waiters.pop(flagged: &flagged)

                let currentLifecycle = state.lifecycle
                var flaggedCount = 0
                var skipped = Async.Waiter.Queue.Drain<Async.Waiter.Resumption>()
                flagged.drain { flaggedEntry in
                    flaggedCount += 1

                    let resumption = flaggedEntry.resumption { reason in
                        let outcome: Outcome = Async.Precedence.resolve(
                            [currentLifecycle != .open ? .shutDown : [], reason == .cancelled ? .cancelled : [], reason == .timedOut ? .timedOut : []],
                            success: .success(()),
                            onShutdown: .failure(.shutdown),
                            onCancelled: .failure(.cancelled),
                            onTimeout: .failure(.timeout)
                        )

                        switch outcome {
                        case .failure(.cancelled):
                            state.metrics.cancellations += 1

                        case .failure(.timeout):
                            state.metrics.timeouts += 1

                        default:
                            break
                        }
                        return outcome
                    }

                    skipped.enqueue(resumption)
                }
                state.metrics.waiters -= flaggedCount

                guard let entry = eligible else {

                    state.available += 1
                    if skipped.isEmpty {
                        return .none
                    }
                    return .skippedOnly(skipped)
                }

                state.metrics.waiters -= 1
                state.metrics.acquisitions += 1
                state.metrics.outstanding += 1
                state.metrics.peak = max(
                    state.metrics.peak,
                    state.metrics.outstanding
                )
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
            _state.withLock { $0.metrics }
        }
    }
#endif
