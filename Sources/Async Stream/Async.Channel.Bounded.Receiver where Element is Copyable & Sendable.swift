#if Clock
    import Async
    public import Async_Broadcast
    public import Async_Channel
    internal import Ownership

    extension Async.Channel.Bounded.Receiver where Element: Copyable & Sendable {

        public consuming func stream() -> Async.Stream<Element> {
            Async.Stream(from: consume self)
        }
    }
#endif
