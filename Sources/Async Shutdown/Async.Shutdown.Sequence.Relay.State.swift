#if !hasFeature(Embedded)
    extension Async.Shutdown.Sequence.Relay {

        @safe
        struct State: Sendable {
            var isOver = false
            var isCancelled = false
            var isAsked = false
            var producer: UnsafeContinuation<Bool, Never>?
            var consumer: UnsafeContinuation<Result<Base.Element?, Base.Failure>, Never>?
            var task: Task<Void, Never>?
        }
    }
#endif
