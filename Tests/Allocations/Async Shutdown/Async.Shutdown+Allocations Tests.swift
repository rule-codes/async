#if (os(macOS) || os(Linux)) && !DEBUG
    import Async_Shutdown
    import Benchmark
    import Testing
    #if canImport(Async)
        import Async
    #endif

    extension Allocations {

        static let numbers = Async.Shutdown.Sequence(AsyncStream<Int> { _ in })

        // CEILING: The iterator keeps the base iterator in a box that the task asking the base for the next element reaches too.
        @Test(.timeLimit(.minutes(1)))
        func `Async.Shutdown.Sequence.makeAsyncIterator() boxes the base iterator`() {
            Self.record("Async.Shutdown.Sequence.makeAsyncIterator()", expected: 1) {
                Benchmark.consume(Self.numbers.makeAsyncIterator())
            }
        }

        // CEILING: The work runs in a task of its own, which the request cancels; the count is the task and what running it to its end takes.
        @Test(.timeLimit(.minutes(1)))
        func `Async.Shutdown.cancelling(_:) runs its work in a task`() async {
            await Self.record("Async.Shutdown.cancelling(_:)", expected: 8) {
                await Async.Shutdown.cancelling {}
            }
        }

        // CEILING: A scope is a shutdown of its own, bound for the work: the object, what it keeps to leave the one it follows, the handler it leaves there and the binding.
        @Test(.timeLimit(.minutes(1)))
        func `Async.Shutdown.scope(_:) makes a shutdown of its own`() async {
            let shutdown = Async.Shutdown()
            await Self.record("Async.Shutdown.scope(_:)", expected: 6) {
                await shutdown.scope {}
            }
        }
    }
#endif
