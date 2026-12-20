#if Clock
    import Async
    internal import Async_Semaphore
    internal import Buffer
    internal import Buffer_Linear
    internal import Buffer_Ring
    import Clock_Concurrency
    internal import Memory
    internal import Buffer_Sharing
    internal import Storage
    internal import Store

    extension Async.Stream.Buffer.Time.State {
        struct Progress: ~Copyable {
            var queue: Queue<Element> = .init()
            var upstreamDone: Bool = false
        }
    }

    extension Async.Stream.Buffer.Time.State.Progress {
        mutating func drain() -> [Element] {
            var result: [Element] = []
            queue.drain { result.append($0) }
            return result
        }
    }
#endif
