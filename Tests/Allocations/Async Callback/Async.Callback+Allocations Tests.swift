#if (os(macOS) || os(Linux)) && !DEBUG
    import Async_Callback
    import Benchmark
    import Testing

    extension Allocations {

        // CEILING: A callback of a value keeps the value in the context of its closure: one allocation.
        @Test
        func `Async.Callback.init(value:) keeps its value`() {
            Self.record("Async.Callback.init(value:)", expected: 1) {
                Benchmark.consume(Async.Callback(value: 1))
            }
        }
    }
#endif
