#if Semaphore && !hasFeature(Embedded)
    package import Async

    extension Async.Semaphore {

        package final class Exclusive<Value: ~Copyable> {
            // SAFETY: a one-permit semaphore is a lock held across an await: it keeps one call at a time in `access`, for the whole body, which neither Mutex nor an actor, which is reentrant, can do.
            private let turn = Async.Semaphore(capacity: .one)

            private var value: Value

            package init(_ value: consuming sending Value) {
                self.value = value
            }
        }
    }

    // SAFETY: `value` is reached only inside `access`, which holds the one permit of `turn` for the whole body, so one call at a time reaches it.
    extension Async.Semaphore.Exclusive: @unchecked Sendable where Value: ~Copyable & Sendable {}

    extension Async.Semaphore.Exclusive where Value: ~Copyable {

        nonisolated(nonsending)
            package func access<Result>(
                _ body: (inout Value) async -> sending Result
            ) async throws(Async.Semaphore.Error) -> sending Result
        {
            try await turn.wait()
            defer { turn.signal() }
            return await body(&value)
        }
    }
#endif
