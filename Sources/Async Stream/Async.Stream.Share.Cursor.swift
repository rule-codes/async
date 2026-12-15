#if Clock
    import Async
    public import Async_Broadcast
    public import Async_Semaphore

    extension Async.Stream.Share {

        @usableFromInline
        actor Cursor {
            @usableFromInline
            let subscription: Async.Broadcast<Element>.Subscription

            @usableFromInline
            var iterator: Async.Broadcast<Element>.Subscription.AsyncIterator

            @usableFromInline
            let keepAlive: Async.Stream<Element>.Share.State

            // swift-linter:disable:next lock without reason
            // REASON: a one-permit semaphore is a lock held across an await: it keeps one call at a time while that call awaits upstream, which neither Mutex nor an actor, which is reentrant, can do.
            @usableFromInline
            let turn = Async.Semaphore(capacity: 1)

            @usableFromInline
            init(state: Async.Stream<Element>.Share.State) {
                let subscription = state.broadcast.subscribe()
                self.subscription = subscription
                self.iterator = subscription.makeAsyncIterator()
                self.keepAlive = state
            }

            deinit {
                subscription.cancel()
            }
        }
    }

    extension Async.Stream.Share.Cursor {
        @usableFromInline
        func next() async -> Element? {
            do throws(Async.Semaphore.Error) {
                try await turn.wait()
            } catch {
                return nil
            }
            defer { turn.signal() }
            var localIterator = iterator
            let result: Element?
            do throws(Async.Broadcast<Element>.Error) {
                result = try await localIterator.next()
            } catch {
                result = nil
            }
            // swift-linter:disable:next state split across await
            // REASON: `turn` lets one call of `next()` run at a time, so no other call changes `iterator` across the await.
            iterator = localIterator
            return result
        }
    }
#endif
