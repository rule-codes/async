#if Clock
    import Async
    internal import Async_Semaphore
    import Ownership

    extension Async.Stream.Drop.While {
        struct Progress: Sendable {
            let box: Async.Stream<Element>.Iterator.Box<Async.Stream<Element>.Iterator>
            var dropping: Bool = true
        }
    }
#endif
