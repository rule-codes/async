#if Clock
    import Async
    public import Async_Broadcast
    internal import Async_Channel
    internal import Ownership

    extension Async.Broadcast {

        public var stream: Async.Stream<Element> {
            Async.Stream(from: self)
        }
    }
#endif
