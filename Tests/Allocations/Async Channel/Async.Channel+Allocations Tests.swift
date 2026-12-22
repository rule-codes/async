#if (os(macOS) || os(Linux)) && !DEBUG
    import Async_Channel
    import Benchmark
    import Testing
    #if canImport(Async)
        import Async
    #endif

    extension Allocations {

        // CEILING: A channel holds its line and the line's queues of kept values and waiting senders.
        @Test
        func `Async.Channel.ends(capacity:) holds its line`() {
            Self.record("Async.Channel.ends(capacity:)", expected: 5) {
                Benchmark.consume(Async.Channel<Int, CancellationError>.ends(capacity: 1))
            }
        }

        // CEILING: A channel holds its line and the line's queues of kept values and waiting senders.
        @Test
        func `Async.Channel.unbounded() holds its line`() {
            Self.record("Async.Channel.unbounded()", expected: 5) {
                Benchmark.consume(Async.Channel<Int, CancellationError>.unbounded())
            }
        }
    }
#endif
