#if Clock
    public import Async
    internal import Buffer
    import Buffer_Linear
    internal import Buffer_Ring
    internal import Memory
    import Buffer_Sharing
    import Storage
    import Store

    extension Async.Stream.Replay {

        @usableFromInline
        final class Subscription: Sendable {
            // SAFETY: the forwarding task delivers synchronously and a cancellation handler wakes the waiting next synchronously, so an actor cannot hold the queue; the queue, the waiter and the end change together, which an atomic cannot do.
            let storage: Lock<Storage>

            @usableFromInline
            init(replay: sending [Element], finished: Bool) {
                var queue = Queue<Element>()
                for element in replay { queue.enqueue(element) }
                self.storage = Lock(Storage(queue: queue, finished: finished))
            }
        }
    }

    extension Async.Stream.Replay.Subscription {

        @usableFromInline
        func receive(_ element: sending Element) {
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
        func finish() {
            storage.withLock { $0.finish() }
        }

        @usableFromInline
        func next() async -> Element? {
            await withTaskCancellationHandler {
                await withCheckedContinuation { (continuation: CheckedContinuation<Element?, Never>) in
                    storage.withLock { storage in
                        if let element = storage.queue.dequeue() {
                            continuation.resume(returning: element)
                        } else if storage.finished || Task.isCancelled {
                            storage.finished = true
                            continuation.resume(returning: nil)
                        } else {
                            storage.continuation = continuation
                        }
                    }
                }
            } onCancel: {
                finish()
            }
        }
    }
#endif
