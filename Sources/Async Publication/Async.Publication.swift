#if !hasFeature(Embedded)
    import Synchronization
#endif

extension Async {

    public final class Publication<Value: Sendable>: Sendable {
        // swift-linter:disable:next lock without reason
        // REASON: publish(_:) and take() are synchronous and run on any thread, so an actor cannot hold the value; an optional value of any type does not fit an atomic.
        private let _state: Lock<Value?>

        public init(_ initial: sending Value? = nil) {
            self._state = Lock(initial)
        }
    }
}

extension Async.Publication {

    public func publish(_ value: sending Value) {
        _state.withLock { $0 = value }
    }

    public func take() -> Value? {
        _state.withLock { current in
            let value = current
            current = nil
            return value
        }
    }
}
