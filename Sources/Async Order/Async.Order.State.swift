#if !hasFeature(Embedded)
    import Async

    extension Async.Order {

        struct State {
            var count = 0
            var newest: (@Sendable () async -> Void)? = nil
            var cancellations: [Swift::Int: @Sendable () -> Void] = [:]
        }
    }
#endif
