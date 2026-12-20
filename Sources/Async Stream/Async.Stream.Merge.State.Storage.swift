#if Clock
    import Async
    internal import Buffer
    import Buffer_Linear
    internal import Buffer_Ring
    internal import Memory
    import Buffer_Sharing
    import Storage
    import Store

    extension Async.Stream.Merge.State {
        struct Storage: ~Copyable {
            var queue: Queue<Element> = .init()
            var continuation: CheckedContinuation<Element?, Never>?
            var completed = 0
            var cancelled = false
        }
    }

    extension Async.Stream.Merge.State.Storage {
        var isFinished: Bool { cancelled || completed >= 2 }
    }
#endif
