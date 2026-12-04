#if !hasFeature(Embedded) && canImport(Darwin)
    public import Darwin.os.lock

    extension Async {

        public struct Mutex<Value: ~Copyable>: ~Copyable {

            @usableFromInline
            let _lockRaw: _Lock

            @usableFromInline
            let _valueRaw: _Value

            @inlinable
            public init(_ value: consuming sending Value) {
                _lockRaw = _Lock()
                _valueRaw = _Value()
                unsafe _lockPointer().initialize(to: os_unfair_lock_s())
                unsafe _valuePointer().initialize(to: value)
            }
        }
    }

    // swift-linter:disable:next unchecked sendable without reason
    // REASON: `_lockRaw` guards every access to `_valueRaw`: `withLock` and `withLockIfAvailable` reach the value only between lock and unlock.
    // swift-linter:disable:next unconditional unchecked sendable
    // REASON: a lock may hold any value, as the standard library's `Mutex` does: the value is handed in and out as `sending`, and only one thread reaches it at a time.
    extension Async.Mutex: @unchecked Sendable where Value: ~Copyable {}

    // swift-linter:disable:next unchecked sendable without reason
    // REASON: the value's raw storage is reached only while `_lockRaw` is held, in `withLock` and `withLockIfAvailable`.
    extension Async.Mutex._Value: @unchecked Sendable where Value: ~Copyable {}

    extension Async.Mutex where Value: ~Copyable {
        @usableFromInline
        func _lockPointer() -> UnsafeMutablePointer<os_unfair_lock_s> {
            withUnsafePointer(to: _lockRaw) { base in
                unsafe UnsafeMutablePointer(
                    mutating: UnsafeRawPointer(base)
                        .assumingMemoryBound(to: os_unfair_lock_s.self)
                )
            }
        }

        @usableFromInline
        func _valuePointer() -> UnsafeMutablePointer<Value> {
            withUnsafePointer(to: _valueRaw) { base in
                unsafe UnsafeMutablePointer(
                    mutating: UnsafeRawPointer(base)
                        .assumingMemoryBound(to: Value.self)
                )
            }
        }

        @usableFromInline
        func _lock() { unsafe os_unfair_lock_lock(_lockPointer()) }

        @usableFromInline
        func _unlock() { unsafe os_unfair_lock_unlock(_lockPointer()) }
    }

    extension Async.Mutex where Value: ~Copyable {

        @inlinable
        public borrowing func withLock<T: ~Copyable, E: Swift::Error>(
            _ body: (inout sending Value) throws(E) -> sending T
        ) throws(E) -> sending T {
            _lock()
            defer { _unlock() }
            return try unsafe body(&_valuePointer().pointee)
        }

        @inlinable
        // swift-linter:disable:next compound identifier
        // REASON: the name is the one the standard library's `Synchronization.Mutex` gives this operation, so a caller can move between the two locks without a rename.
        public borrowing func withLockIfAvailable<T: ~Copyable, E: Swift::Error>(
            _ body: (inout sending Value) throws(E) -> sending T
        ) throws(E) -> sending T? {
            guard unsafe os_unfair_lock_trylock(_lockPointer()) else { return nil }
            defer { _unlock() }
            return try unsafe body(&_valuePointer().pointee)
        }
    }

#elseif !hasFeature(Embedded) && canImport(Synchronization)
    public import Synchronization

    extension Async {

        public typealias Mutex = Synchronization.Mutex
    }

#else

    extension Async {

        // swift-linter:disable:next unchecked sendable without reason
        // REASON: this branch builds only for Embedded or a platform without threads, where one thread runs everything, so no lock is needed.
        // swift-linter:disable:next unconditional unchecked sendable
        // REASON: this branch builds only for Embedded or a platform without threads, where one thread runs everything, so no lock is needed.
        public final class Mutex<Value: ~Copyable>: @unchecked Sendable {
            @usableFromInline
            var _value: Value

            @inlinable
            public init(_ value: consuming sending Value) {
                self._value = value
            }
        }
    }

    extension Async.Mutex where Value: ~Copyable {

        @inlinable
        public func withLock<T: ~Copyable, E: Swift::Error>(
            _ body: (inout sending Value) throws(E) -> sending T
        ) throws(E) -> sending T {
            try body(&_value)
        }

        @inlinable
        // swift-linter:disable:next compound identifier
        // REASON: the name is the one the standard library's `Synchronization.Mutex` gives this operation, so a caller can move between the two locks without a rename.
        public func withLockIfAvailable<T: ~Copyable, E: Swift::Error>(
            _ body: (inout sending Value) throws(E) -> sending T
        ) throws(E) -> sending T? {
            try body(&_value)
        }
    }

#endif

#if !hasFeature(Embedded) && canImport(Synchronization)

    extension Async.Mutex where Value: ~Copyable {

        @inlinable
        public func withLock<V: ~Copyable & Sendable, T: ~Copyable, E: Swift::Error>(
            consuming value: consuming sending V,
            body: (inout sending Value, consuming V) throws(E) -> sending T
        ) throws(E) -> sending T {
            var slot: V? = value
            return try withLock { (state: inout sending Value) throws(E) -> T in
                guard let value = slot.take() else {
                    preconditionFailure(
                        "Async.Mutex.withLock(consuming:body:): value slot was empty"
                    )
                }
                return try body(&state, value)
            }
        }
    }

    extension Async.Mutex where Value: ~Copyable {

        @inlinable
        public func withLock<V: ~Copyable & Sendable, T: ~Copyable, E: Swift::Error>(
            deposit value: consuming sending V,
            body: (inout sending Value, inout V?) throws(E) -> sending T
        ) throws(E) -> sending T {
            var slot: V? = value
            return try withLock { (state: inout sending Value) throws(E) -> T in
                try body(&state, &slot)
            }
        }
    }

#endif
