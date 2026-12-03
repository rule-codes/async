#if Clock
    public import Async

    extension Async.Stream.Replay {

        @usableFromInline
        actor Cursor {
            @usableFromInline
            let state: Async.Stream<Element>.Replay.State

            @usableFromInline
            let connection: Async.Stream<Element>.Replay.Connection

            @usableFromInline
            var subscription: Async.Stream<Element>.Replay.Subscription?

            @usableFromInline
            init(
                state: Async.Stream<Element>.Replay.State,
                connection: Async.Stream<Element>.Replay.Connection
            ) {
                self.state = state
                self.connection = connection
            }

            deinit {
                if let subscription {
                    let state = self.state
                    // swift-linter:disable:next discarded task
                    // REASON: a deinit cannot await, so the clean-up of a cursor that is gone runs in a task of its own; nothing is left to await or cancel it.
                    Task { await state.unsubscribe(subscription) }
                }
            }
        }
    }

    extension Async.Stream.Replay.Cursor {
        @usableFromInline
        func next() async -> Element? {
            if subscription == nil {
                let fresh = await state.subscribe()
                if subscription == nil {
                    subscription = fresh
                } else {
                    await state.unsubscribe(fresh)
                }
            }
            guard let subscription else {
                preconditionFailure("the cursor subscribed above")
            }
            return await subscription.next()
        }
    }
#endif
