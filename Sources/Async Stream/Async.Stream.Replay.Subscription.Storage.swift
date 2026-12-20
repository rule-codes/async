#if Clock
    import Async
    internal import Buffer
    import Buffer_Linear
    internal import Buffer_Ring
    internal import Memory
    import Buffer_Sharing
    import Storage
    import Store

    extension Async.Stream.Replay.Subscription {
        struct Storage: ~Copyable {
            var queue: Queue<Element>
            var continuation: CheckedContinuation<Element?, Never>?
            var finished: Bool

            init(queue: consuming Queue<Element>, finished: Bool) {
                self.queue = queue
                self.continuation = nil
                self.finished = finished
            }
        }
    }

    extension Async.Stream.Replay.Subscription.Storage {

        mutating func finish() {
            finished = true
            guard let continuation else { return }
            self.continuation = nil
            continuation.resume(returning: nil)
        }
    }
#endif
