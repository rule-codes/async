#if Clock
    import Async
    internal import Async_Semaphore
    import Clock_Concurrency

    extension Async.Stream.Debounce.State {
        struct Progress: Sendable {
            var pending: Element?
            var upstreamDone: Bool = false
        }
    }

    extension Async.Stream.Debounce.State.Progress {
        mutating func takePending() -> Element? {
            defer { pending = nil }
            return pending
        }
    }
#endif
