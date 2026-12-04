#if Clock
    import Async
    public import Async_Broadcast
    internal import Ownership

    extension Async.Stream {

        public init(from broadcast: Async.Broadcast<Element>) {
            self.init {
                let subscription = broadcast.subscribe()
                let box = Async.Stream<Element>.Iterator.Box(subscription.makeAsyncIterator())
                return Iterator {
                    await box.next()
                }
            }
        }
    }
#endif
