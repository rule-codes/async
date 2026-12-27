#if !hasFeature(Embedded)
    public import Synchronization

    extension Async.Callback where Value: Sendable {

        @safe
        @usableFromInline
        final class Answer: Sendable {

            @usableFromInline
            let isGiven = Atomic(false)

            @usableFromInline
            let continuation: UnsafeContinuation<Value, Never>

            @inlinable
            init(_ continuation: UnsafeContinuation<Value, Never>) {
                unsafe self.continuation = continuation
            }
        }
    }

    extension Async.Callback.Answer {

        @inlinable
        func give(_ value: sending Value) {
            guard !isGiven.exchange(true, ordering: .relaxed) else { return }
            unsafe continuation.resume(returning: value)
        }
    }
#endif
