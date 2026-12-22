#if Semaphore
    public import Async_Lifecycle
    internal import Async_Precedence
    public import Async
    public import Async_Waiter
    internal import Buffer_Ring
    internal import Memory
    public import Queue
    internal import Storage

    extension Async.Semaphore {

        @usableFromInline
        package struct State: ~Copyable {

            @usableFromInline
            let capacity: Int

            @usableFromInline
            var available: Int

            @usableFromInline
            var waiters: Async.Waiter.Queue.Unbounded<Outcome, Void>

            @usableFromInline
            var lifecycle: Async.Lifecycle.State

            @usableFromInline
            var metrics: Async.Semaphore.Metrics

            @usableFromInline
            init(capacity: Int) {
                self.capacity = capacity
                self.available = capacity
                self.waiters = Async.Waiter.Queue.Unbounded()
                self.lifecycle = .open
                self.metrics = Metrics()
            }
        }
    }

    extension Async.Semaphore.State {

        mutating func outcome(of reason: Async.Waiter.Flag.Reason?) -> Async.Semaphore.Outcome {
            let outcome: Async.Semaphore.Outcome = Async.Precedence.resolve(
                [lifecycle.isOpen ? [] : .shutDown, reason == .cancelled ? .cancelled : [], reason == .timedOut ? .timedOut : []],
                success: .success(()),
                onShutdown: .failure(.shutdown),
                onCancelled: .failure(.cancelled),
                onTimeout: .failure(.timeout)
            )
            switch outcome {
            case .failure(.cancelled): metrics.cancellations += 1
            case .failure(.timeout): metrics.timeouts += 1
            default: break
            }
            return outcome
        }
    }

    extension Async.Semaphore {

        @usableFromInline
        typealias Outcome = Result<Void, Async.Semaphore.Error>
    }
#endif
