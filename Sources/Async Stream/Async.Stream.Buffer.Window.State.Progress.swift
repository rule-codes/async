#if Clock
    import Async
    internal import Async_Semaphore
    internal import Buffer
    import Buffer_Linear
    internal import Buffer_Ring
    import Clock_Concurrency
    internal import Memory
    import Buffer_Sharing
    import Storage
    import Store

    extension Async.Stream.Buffer.Window.State {
        struct Progress: ~Copyable {
            var queue: Queue<Element> = .init()
            var elementCount: Int = 0
            var upstreamDone: Bool = false
        }
    }

    extension Async.Stream.Buffer.Window.State.Progress {
        mutating func drain() -> [Element] {
            var result: [Element] = []
            queue.drain { result.append($0) }
            elementCount = 0
            return result
        }

        mutating func take(_ count: Int) -> [Element] {
            var result: [Element] = []
            for _ in 0..<count {
                guard let element = queue.dequeue() else { break }
                result.append(element)
            }
            elementCount -= result.count
            return result
        }
    }
#endif
