#if !hasFeature(Embedded)

    import Synchronization

    extension Async {

        public final class Completion<Success: Sendable, Failure: Swift::Error>: Sendable {

            private let _state: Atomic<State>
            // swift-linter:disable:next lock without reason
            // REASON: the synchronous transitions complete, fail, cancel and timeout resume the waiters, so an actor cannot hold them; the waiters and the result change together, which an atomic cannot do. The state beside it is the atomic.
            private let _outcome: Lock<Outcome>

            public init() {
                self._state = Atomic(.pending)
                self._outcome = Lock(Outcome())
            }
        }
    }

    extension Async.Completion {

        public typealias Result = Swift::Result<
            Success, Async.Completion<Success, Failure>.Error
        >
    }

    extension Async.Completion {

        fileprivate struct Outcome: Sendable {
            var waiters: [CheckedContinuation<Result, Never>] = []
            var result: Result? = nil
        }

        nonisolated(nonsending)
            public func result() async -> Result
        {
            await withCheckedContinuation { continuation in
                let immediate: Result? = _outcome.withLock { outcome in
                    if let result = outcome.result {
                        return result
                    }
                    outcome.waiters.append(continuation)
                    return nil
                }
                if let immediate {
                    continuation.resume(returning: immediate)
                }
            }
        }

        private func finish(_ result: Result) {
            let waiters = _outcome.withLock { outcome in
                outcome.result = result
                let waiters = outcome.waiters
                outcome.waiters = []
                return waiters
            }
            for waiter in waiters {
                waiter.resume(returning: result)
            }
        }
    }

    extension Async.Completion {

        public func start() throws(Transition.Error) {
            let (exchanged, _) = _state.compareExchange(
                expected: .pending,
                desired: .running,
                ordering: .acquiringAndReleasing
            )
            guard exchanged else { throw .alreadyDone }
        }

        public func complete(_ value: sending Success) throws(Transition.Error) {
            let (exchanged, _) = _state.compareExchange(
                expected: .running,
                desired: .completed,
                ordering: .acquiringAndReleasing
            )
            guard exchanged else { throw .alreadyDone }
            finish(.success(value))
        }

        public func timeout() throws(Transition.Error) {
            let (exchanged, _) = _state.compareExchange(
                expected: .running,
                desired: .timedOut,
                ordering: .acquiringAndReleasing
            )
            guard exchanged else { throw .alreadyDone }
            finish(.failure(.timeout))
        }

        public func cancel() throws(Transition.Error) {

            var (exchanged, original) = _state.compareExchange(
                expected: .pending,
                desired: .cancelled,
                ordering: .acquiringAndReleasing
            )
            if !exchanged && original == .running {
                (exchanged, _) = _state.compareExchange(
                    expected: .running,
                    desired: .cancelled,
                    ordering: .acquiringAndReleasing
                )
            }
            guard exchanged else { throw .alreadyDone }
            finish(.failure(.cancelled))
        }

        public func fail(_ error: Failure) throws(Transition.Error) {

            let (exchanged, _) = _state.compareExchange(
                expected: .pending,
                desired: .failed,
                ordering: .acquiringAndReleasing
            )
            guard exchanged else { throw .alreadyDone }
            finish(.failure(.failure(error)))
        }
    }

    extension Async.Completion where Failure == Never {

        public func fail(_ error: Async.Completion<Success, Never>.Error) throws(Transition.Error) {
            switch error {
            case .timeout:
                try timeout()

            case .cancelled:
                try cancel()

            case .failure(let never):
                switch never {}
            }
        }
    }

    extension Async.Completion {

        public var state: State {
            _state.load(ordering: .acquiring)
        }

        public var isTerminal: Bool {
            switch state {
            case .pending, .running:
                return false

            case .completed, .timedOut, .cancelled, .failed:
                return true
            }
        }
    }

#endif
