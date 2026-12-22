#if (os(macOS) || os(Linux)) && !DEBUG
    import Async_Fanout
    import Benchmark
    import Testing
    #if canImport(Async)
        import Async
    #endif

    extension Allocations {

        static let fanout = Async.Fanout(jobs: 1)

        // CEILING: A child task for each item with its closure, the task group and the two arrays.
        @Test
        func `Async.Fanout.map(_:_:completed:) over three items`() {
            Self.record("Async.Fanout.map(_: [Item], _: (Item) -> Result, completed: (Swift::Int) -> Void)", expected: 17) {
                Benchmark.consume(await Self.fanout.map([1, 2, 3]) { $0 } as [Int])
            }
        }
    }
#endif
