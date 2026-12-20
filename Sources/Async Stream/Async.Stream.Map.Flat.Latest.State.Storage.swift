#if Clock
    import Async
    internal import Buffer
    import Buffer_Linear
    internal import Buffer_Ring
    import Memory
    import Buffer_Sharing
    internal import Standard_Library_Extensions
    import Storage
    import Store

    extension Async.Stream.Map.Flat.Latest.State {
        struct Storage: ~Copyable {
            var innerTask: Task<Void, Never>?
            var generation: Int = 0
            var queue: Queue<U> = .init()
            var continuation: CheckedContinuation<U?, Never>?
            var outerDone: Bool = false
            var innerActive: Bool = false
            var cancelled: Bool = false
        }
    }

    extension Async.Stream.Map.Flat.Latest.State.Storage {
        var isFinished: Bool { cancelled || (outerDone && !innerActive) }

        mutating func resumeIfFinished() {
            guard isFinished, let continuation else { return }
            self.continuation = nil
            continuation.resume(returning: nil)
        }
    }
#endif
