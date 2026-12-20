#if Clock
    import Async
    internal import Async_Semaphore
    internal import Buffer
    import Buffer_Linear
    internal import Buffer_Ring
    internal import Memory
    import Ownership
    import Buffer_Sharing
    internal import Storage
    import Store

    extension Async.Stream.Transducer.Run {
        struct Progress: ~Copyable, Sendable {
            let box: Async.Stream<Element>.Iterator.Box<Async.Stream<Element>.Iterator>
            var state: State
            var queue: Queue<Output> = .init()
            var upstreamDone: Bool = false

            init(box: Async.Stream<Element>.Iterator.Box<Async.Stream<Element>.Iterator>, state: State) {
                self.box = box
                self.state = state
            }
        }
    }
#endif
