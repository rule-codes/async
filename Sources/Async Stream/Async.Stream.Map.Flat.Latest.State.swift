#if Clock
    public import Async
    internal import Buffer
    import Buffer_Linear
    internal import Buffer_Ring
    import Memory
    import Buffer_Sharing
    internal import Standard_Library_Extensions
    import Storage
    import Store

    extension Async.Stream.Map.Flat.Latest {
        @usableFromInline
        final class State<U: Sendable>: Sendable {
            // SAFETY: the inner task delivers synchronously, and a cancellation handler and the cursor's deinit cancel synchronously, so an actor cannot hold the queue; the queue, the waiter, the inner task and its generation change together, which an atomic cannot do.
            let storage: Lock<Storage>

            @usableFromInline
            init() {
                self.storage = Lock(Storage())
            }
        }
    }

    extension Async.Stream.Map.Flat.Latest.State {
        @usableFromInline
        func switchInner(to stream: Async.Stream<U>) {
            storage.withLock { storage in
                guard !storage.cancelled else { return }
                storage.innerTask?.cancel()
                storage.generation += 1
                storage.innerActive = true
                let current = storage.generation
                storage.innerTask = Task { [self] in
                    for await element in stream {
                        receiveInner(element, generation: current)
                    }
                    finishInner(generation: current)
                }
            }
        }

        @usableFromInline
        func receiveInner(_ element: sending U, generation current: Int) {
            storage.withLock { storage in
                guard !storage.cancelled, current == storage.generation else { return }
                if let continuation = storage.continuation {
                    storage.continuation = nil
                    continuation.resume(returning: element)
                } else {
                    storage.queue.enqueue(element)
                }
            }
        }

        @usableFromInline
        func finishInner(generation current: Int) {
            storage.withLock { storage in
                guard current == storage.generation else { return }
                storage.innerActive = false
                storage.resumeIfFinished()
            }
        }

        @usableFromInline
        func finishOuter() {
            storage.withLock { storage in
                storage.outerDone = true
                storage.resumeIfFinished()
            }
        }

        @usableFromInline
        func next() async -> U? {
            await withTaskCancellationHandler {
                await withCheckedContinuation { (continuation: CheckedContinuation<U?, Never>) in
                    let cancelled = storage.withLock { storage in
                        if let element = storage.queue.dequeue() {
                            continuation.resume(returning: element)
                        } else if storage.isFinished {
                            continuation.resume(returning: nil)
                        } else if Task.isCancelled {
                            return true
                        } else {
                            storage.continuation = continuation
                        }
                        return false
                    }
                    if cancelled {
                        cancel()
                        continuation.resume(returning: nil)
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
                storage.innerTask?.cancel()
                storage.innerTask = nil
                storage.resumeIfFinished()
            }
        }
    }
#endif
