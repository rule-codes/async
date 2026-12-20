#if Clock
    public import Async
    internal import Buffer
    import Buffer_Linear
    internal import Buffer_Ring
    internal import Memory
    import Buffer_Sharing
    import Storage
    import Store

    extension Async.Stream.Combine {

        @usableFromInline
        final class State<A: Sendable, B: Sendable>: Sendable {
            // SAFETY: the producers update synchronously and a cancellation handler wakes the waiting receive synchronously, so an actor cannot hold the latest values; the values, the queue, the waiter and the flags change together, which an atomic cannot do.
            let storage: Lock<Storage>

            @usableFromInline
            init() {
                self.storage = Lock(Storage())
            }
        }
    }

    extension Async.Stream.Combine.State {
        @usableFromInline
        func updateA(_ value: sending A) {
            storage.withLock { storage in
                storage.latestA = value
                storage.emit()
            }
        }

        @usableFromInline
        func updateB(_ value: sending B) {
            storage.withLock { storage in
                storage.latestB = value
                storage.emit()
            }
        }

        @usableFromInline
        func completeA() {
            storage.withLock { storage in
                storage.aComplete = true
                storage.finish()
            }
        }

        @usableFromInline
        func completeB() {
            storage.withLock { storage in
                storage.bComplete = true
                storage.finish()
            }
        }

        @usableFromInline
        func receive() async -> (A, B)? {
            await withTaskCancellationHandler {
                await withCheckedContinuation { (continuation: CheckedContinuation<(A, B)?, Never>) in
                    storage.withLock { storage in
                        if let element = storage.queue.dequeue() {
                            continuation.resume(returning: element)
                        } else if storage.isFinished || Task.isCancelled {
                            if Task.isCancelled { storage.cancelled = true }
                            continuation.resume(returning: nil)
                        } else {
                            storage.continuation = continuation
                        }
                    }
                }
            } onCancel: {
                cancel()
            }
        }

        @usableFromInline
        func cancel() {
            storage.withLock { storage in
                storage.cancelled = true
                storage.finish()
            }
        }
    }
#endif
