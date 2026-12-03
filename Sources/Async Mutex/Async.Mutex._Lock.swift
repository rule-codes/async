#if !hasFeature(Embedded) && canImport(Darwin)
    internal import Darwin.os.lock

    extension Async.Mutex where Value: ~Copyable {
        @safe
        @_rawLayout(like: os_unfair_lock_s)
        @usableFromInline
        // swift-linter:disable:next unchecked sendable without reason
        // REASON: the storage is `@_rawLayout` like `os_unfair_lock_s`, which Sendable checking cannot see; the lock itself is what makes concurrent use sound.
        struct _Lock: ~Copyable, @unchecked Sendable {
            @inlinable package init() {}
        }
    }
#endif
