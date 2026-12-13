#if (os(macOS) || os(Linux)) && !DEBUG
    import Async_Completion
    import Benchmark
    import Testing

    extension Allocations {

        // CEILING: Starting is one exchange of the state and makes no allocation. A completion starts once, so each
        //   run makes its own; the count of a start on a completion that already started is the error path.
        @Test
        func `Async.Completion.start() of a new completion`() {
            Self.record("Async.Completion.start()", expected: 0) {
                let completion = Async.Completion<Int, Never>()
                do throws(Async.Completion<Int, Never>.Transition.Error) {
                    Benchmark.consume(try completion.start())
                } catch {}
            }
        }
    }
#endif
