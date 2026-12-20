#if Clock
    public import Async
    internal import Buffer
    internal import Buffer_Ring
    internal import Cardinal
    internal import Memory
    internal import Storage

    extension Async.Stream.Replay {

        @usableFromInline
        final class State: Sendable {
            // SAFETY: a subscriber leaves from a cursor's deinit, which is synchronous, so an actor cannot hold the subscribers; the ring, the subscribers and the end change together, which an atomic cannot do.
            let storage: Lock<Storage>

            @usableFromInline
            init(bufferSize: Int) {
                let capacity: Index<Element>.Count
                do throws(Cardinal.Error) {
                    capacity = try Index<Element>.Count(max(1, bufferSize))
                } catch {
                    preconditionFailure("a capacity of at least one is a valid count: \(error)")
                }
                self.storage = Lock(Storage(ring: .init(minimumCapacity: capacity)))
            }
        }
    }

    extension Async.Stream.Replay.State {

        @usableFromInline
        func send(_ element: sending Element) {
            storage.withLock { storage in
                if storage.ring.isFull {
                    _ = storage.ring.pop(from: .front)
                }
                storage.ring.push(element, to: .back)
                for subscription in storage.subscriptions {
                    subscription.receive(element)
                }
            }
        }

        @usableFromInline
        func finish() {
            storage.withLock { storage in
                storage.finished = true
                for subscription in storage.subscriptions {
                    subscription.finish()
                }
            }
        }

        @usableFromInline
        func subscribe() -> Async.Stream<Element>.Replay.Subscription {
            storage.withLock { storage in
                var replay: [Element] = []
                storage.ring.forEach { replay.append($0) }
                let subscription = Async.Stream<Element>.Replay.Subscription(
                    replay: replay,
                    finished: storage.finished
                )
                if !storage.finished {
                    storage.subscriptions.append(subscription)
                }
                return subscription
            }
        }

        @usableFromInline
        func unsubscribe(_ subscription: Async.Stream<Element>.Replay.Subscription) {
            storage.withLock { storage in
                storage.subscriptions.removeAll { $0 === subscription }
            }
        }

        @usableFromInline
        var subscriptionCount: Int {
            storage.withLock { $0.subscriptions.count }
        }
    }
#endif
