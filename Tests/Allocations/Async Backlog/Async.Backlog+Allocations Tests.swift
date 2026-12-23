#if (os(macOS) || os(Linux)) && !DEBUG
    import Async_Backlog
    import Benchmark
    import Testing
    #if canImport(Async)
        import Async
    #endif

    extension Allocations {

        // CEILING: A backlog is an actor that holds its semaphore and the semaphore's queue of waiters.
        @Test(.timeLimit(.minutes(1)))
        func `Async.Backlog.init(bound:) holds its semaphore`() {
            Self.record("Async.Backlog.init(bound:)", expected: 3) {
                Benchmark.consume(Async.Backlog(bound: 1))
            }
        }

        // CEILING: Added work runs in a task of its own, which the backlog keeps until it ends.
        @Test(.timeLimit(.minutes(1)))
        func `Async.Backlog.add(_:) starts a task`() async {
            let backlog = Async.Backlog(bound: 1)
            await Self.record("Async.Backlog.add(_:)", expected: 4) {
                await backlog.add {}
            }
        }
    }
#endif
