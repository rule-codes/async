#if !hasFeature(Embedded)
    extension Async.Shutdown {

        struct State: Sendable {
            var isRequested = false
            var issued = 0
            var handlers: [Swift::Int: @Sendable () -> Void] = [:]
            var followed: [(shutdown: Async.Shutdown, number: Swift::Int)] = []
        }
    }
#endif
