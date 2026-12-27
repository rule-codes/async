#if !hasFeature(Embedded)
    extension Async.Continuation {
        @safe
        @usableFromInline
        enum Storage: Sendable {
            case checkedContinuation(CheckedContinuation<T, Never>)
            case unsafeContinuation(UnsafeContinuation<T, Never>)
            case callback(@Sendable (sending T) -> Void)
        }
    }
#endif
