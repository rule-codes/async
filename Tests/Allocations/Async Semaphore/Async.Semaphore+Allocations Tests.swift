#if (os(macOS) || os(Linux)) && !DEBUG
    import Async_Semaphore
    import Benchmark
    import Testing
    #if canImport(Async)
        import Async
    #endif

    extension Allocations {

        // CEILING: A semaphore holds its queue of waiters and its own storage.
        @Test(.timeLimit(.minutes(1)))
        func `Async.Semaphore.init(capacity:) holds its queue`() {
            Self.record("Async.Semaphore.init(capacity:)", expected: 2) {
                Benchmark.consume(Async.Semaphore(capacity: 1))
            }
        }
    }
#endif
