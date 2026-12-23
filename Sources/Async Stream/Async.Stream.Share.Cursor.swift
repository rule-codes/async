#if Clock
    import Async
    public import Async_Broadcast
    internal import Async_Semaphore

    extension Async.Stream.Share {

        @usableFromInline
        final class Cursor: Sendable {
            @usableFromInline
            let subscription: Async.Broadcast<Element, Never>.Subscription

            let iterator: Async.Semaphore.Exclusive<Async.Broadcast<Element, Never>.Subscription.AsyncIterator>

            @usableFromInline
            let keepAlive: Async.Stream<Element>.Share.State

            @usableFromInline
            init(state: Async.Stream<Element>.Share.State) {
                let subscription = state.broadcast.subscribe()
                self.subscription = subscription
                self.iterator = .init(subscription.makeAsyncIterator())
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
                return try await iterator.access { iterator in
                    do throws(Async.Broadcast<Element, Never>.Interruption) {
                        return try await iterator.next()
                    } catch {
                        return nil
                    }
                }
            } catch {
                return nil
            }
        }
    }
#endif
