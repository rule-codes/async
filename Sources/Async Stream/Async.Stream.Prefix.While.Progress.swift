#if Clock
    import Async
    internal import Async_Semaphore
    import Ownership

    extension Async.Stream.Prefix.While {
        struct Progress: Sendable {
            let box: Async.Stream<Element>.Iterator.Box<Async.Stream<Element>.Iterator>
            var done: Bool = false
        }
    }
#endif
