#if Clock
    import Async
    internal import Async_Semaphore
    import Ownership

    extension Async.Stream.Concat.State {
        struct Progress: Sendable {
            let boxA: Async.Stream<Element>.Iterator.Box<Async.Stream<Element>.Iterator>
            let boxB: Async.Stream<Element>.Iterator.Box<Async.Stream<Element>.Iterator>
            var inFirst: Bool = true
        }
    }
#endif
