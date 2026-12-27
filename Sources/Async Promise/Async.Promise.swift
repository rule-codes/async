#if !hasFeature(Embedded)
    import Synchronization
#endif

extension Async {

    public final class Promise<Value: Sendable>: Sendable {
        // SAFETY: fulfill(_:) and wait(_:) are synchronous and run on any thread, so an actor cannot hold the promise; the value and its waiters change together, which an atomic cannot do.
        private let _state: Lock<State>

        public init() {
            self._state = Lock(State())
        }
    }
}

extension Async.Promise {
    fileprivate struct State: Sendable {
        var waiters: [Async.Continuation<Value>] = []
        var fulfilled: Value? = nil
    }
}

extension Async.Promise {

    @discardableResult
    public func fulfill(_ value: sending Value) -> Bool {
        let waitersToResume: [Async.Continuation<Value>]? = _state.withLock { state in
            guard state.fulfilled == nil else { return nil }
            state.fulfilled = value
            let waiters = state.waiters
            state.waiters = []
            return waiters
        }
        guard let waiters = waitersToResume else { return false }
        for waiter in waiters {
            waiter.resume(returning: value)
        }
        return true
    }

    public func wait(_ callback: @escaping @Sendable (sending Value) -> Void) {
        let immediateValue: Value? = _state.withLock { state in
            if let value = state.fulfilled {
                return value
            }
            state.waiters.append(Async.Continuation(callback))
            return nil
        }
        if let value = immediateValue {
            callback(value)
        }
    }

    public var isFulfilled: Bool {
        _state.withLock { $0.fulfilled != nil }
    }

    public var fulfilled: Value? {
        _state.withLock { $0.fulfilled }
    }
}

#if !hasFeature(Embedded)
    extension Async.Promise {

        nonisolated(nonsending)
            public func value() async -> Value
        {
            if let value = fulfilled { return value }
            return await suspended()
        }

        nonisolated(nonsending)
            func suspended() async -> Value
        {
            await withCheckedContinuation { continuation in
                let immediateValue: Value? = _state.withLock { state in
                    if let value = state.fulfilled {
                        return value
                    }
                    state.waiters.append(Async.Continuation(continuation))
                    return nil
                }
                if let value = immediateValue {
                    continuation.resume(returning: value)
                }
            }
        }
    }
#endif

extension Async.Promise where Value == Void {

    @discardableResult
    public func open() -> Bool {
        fulfill(())
    }

    public func wait(_ callback: @escaping @Sendable () -> Void) {
        (self as Async.Promise<Void>).wait { _ in callback() }
    }

    public var isOpen: Bool {
        isFulfilled
    }
}

#if !hasFeature(Embedded)
    extension Async.Promise where Value == Void {

        nonisolated(nonsending)
            public func wait() async
        {
            _ = await value()
        }
    }
#endif
