#if Clock
    import Async
    internal import Buffer
    import Buffer_Linear
    internal import Buffer_Ring
    internal import Memory
    import Buffer_Sharing
    import Storage
    import Store

    extension Async.Stream.Combine.State {
        struct Storage: ~Copyable {
            var latestA: A?
            var latestB: B?
            var queue: Queue<(A, B)> = .init()
            var continuation: CheckedContinuation<(A, B)?, Never>?
            var aComplete = false
            var bComplete = false
            var cancelled = false
        }
    }

    extension Async.Stream.Combine.State.Storage {
        var isFinished: Bool { cancelled || (aComplete && bComplete) }

        mutating func emit() {
            guard let a = latestA, let b = latestB else { return }
            if let continuation {
                self.continuation = nil
                continuation.resume(returning: (a, b))
            } else {
                queue.enqueue((a, b))
            }
        }

        mutating func finish() {
            guard isFinished, let continuation else { return }
            self.continuation = nil
            continuation.resume(returning: nil)
        }
    }
#endif
