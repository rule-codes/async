#if (os(macOS) || os(Linux)) && !DEBUG
    import Async_Order
    import Benchmark
    import Testing
    #if canImport(Async)
        import Async
    #endif

    extension Allocations {

        // CEILING: Added work runs in a task of its own, which the order keeps a way to cancel and to await until it ends.
        @Test(.timeLimit(.minutes(1)))
        func `Async.Order.add(name:priority:_:) starts a task`() async {
            let order = Async.Order()
            await Self.record("Async.Order.add(name: Swift::String?, priority: TaskPriority?, _: () async -> Success)", expected: 8) {
                await order.add {}.value
            }
        }

        // CEILING: Added work runs in a task of its own, which the order keeps a way to cancel and to await until it ends.
        @Test(.timeLimit(.minutes(1)))
        func `Async.Order.add(name:priority:_:) of throwing work starts a task`() async {
            let order = Async.Order()
            let work: @Sendable () async throws(CancellationError) -> Void = {}
            await Self.record("Async.Order.add(name: Swift::String?, priority: TaskPriority?, _: () async throws(Failure) -> Success)", expected: 8) {
                _ = await order.add(work).result
            }
        }
    }
#endif
