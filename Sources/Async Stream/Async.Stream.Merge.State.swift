#if Clock
    public import Async
    internal import Buffer
    import Buffer_Linear
    internal import Buffer_Ring
    internal import Memory
    import Buffer_Sharing
    import Storage
    import Store

    extension Async.Stream.Merge {

        @usableFromInline
        final class State: Sendable {
            // SAFETY: the producers send synchronously and a cancellation handler wakes the waiting receive synchronously, so an actor cannot hold the queue; the queue, the waiter and the counts change together, which an atomic cannot do.
            let storage: Lock<Storage>

            @usableFromInline
            init() {
                self.storage = Lock(Storage())
            }
        }
    }

    extension Async.Stream.Merge.State {
        @usableFromInline
        func send(_ element: sending Element) {
            storage.withLock { storage in
                if let continuation = storage.continuation {
                    storage.continuation = nil
                    continuation.resume(returning: element)
                } else {
                    storage.queue.enqueue(element)
                }
            }
        }

        @usableFromInline
        func complete() {
            storage.withLock { storage in
                storage.completed += 1
                if storage.isFinished, let continuation = storage.continuation {
                    storage.continuation = nil
                    continuation.resume(returning: nil)
                }
            }
        }

        @usableFromInline
        func receive() async -> Element? {
            await withTaskCancellationHandler {
                await withCheckedContinuation { (continuation: CheckedContinuation<Element?, Never>) in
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
                if let continuation = storage.continuation {
                    storage.continuation = nil
                    continuation.resume(returning: nil)
                }
            }
        }
    }
#endif
