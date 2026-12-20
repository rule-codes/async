#if Clock
    import Async
    import Clock_Concurrency
    import Ownership

    extension Async.Stream.Pull {
        struct Storage: ~Copyable {
            var task: Task<Void, Never>?
            var ready: Element??
            var waiter: CheckedContinuation<Outcome, Never>?
            var timer: Task<Void, Never>?
            var generation: Int = 0
            var cancelled: Bool = false
        }
    }

    extension Async.Stream.Pull.Storage {
        mutating func takeReady() -> Async.Stream<Element>.Pull.Outcome? {
            guard let result = ready else { return nil }
            ready = nil
            guard let element = result else {
                ready = .some(nil)
                return .upstreamComplete
            }
            return .element(element)
        }

        mutating func cancel(generation current: Int) {
            cancelled = true
            task?.cancel()
            task = nil
            timer?.cancel()
            timer = nil
            guard current == generation, let waiter else { return }
            self.waiter = nil
            waiter.resume(returning: .upstreamComplete)
        }
    }
#endif
