#if Clock
    import Async
    internal import Async_Semaphore
    import Ownership

    extension Async.Stream.Map.Flat.State {
        struct Progress: Sendable {
            let outerBox: Async.Stream<Element>.Iterator.Box<Async.Stream<Element>.Iterator>
            var innerBox: Async.Stream<Element>.Iterator.Box<Async.Stream<U>.Iterator>?
        }
    }
#endif
