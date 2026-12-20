#if Clock
    public import Async

    extension Async.Stream.Replay {

        @usableFromInline
        final class Cursor: Sendable {
            @usableFromInline
            let state: Async.Stream<Element>.Replay.State

            @usableFromInline
            let connection: Async.Stream<Element>.Replay.Connection

            // SAFETY: the cursor subscribes on its first next and unsubscribes in its deinit, which is synchronous, so an actor cannot hold the subscription; an optional reference does not fit an atomic.
            let subscription: Lock<Async.Stream<Element>.Replay.Subscription?>

            @usableFromInline
            init(
                state: Async.Stream<Element>.Replay.State,
                connection: Async.Stream<Element>.Replay.Connection
            ) {
                self.state = state
                self.connection = connection
                self.subscription = Lock(nil)
            }

            deinit {
                if let subscription = subscription.withLock({ $0 }) {
                    state.unsubscribe(subscription)
                }
            }
        }
    }

    extension Async.Stream.Replay.Cursor {
        @usableFromInline
        func next() async -> Element? {
            let current = subscription.withLock { subscription in
                if let subscription { return subscription }
                let fresh = state.subscribe()
                subscription = fresh
                return fresh
            }
            return await current.next()
        }
    }
#endif
