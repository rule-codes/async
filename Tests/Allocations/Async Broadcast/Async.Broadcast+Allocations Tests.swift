#if (os(macOS) || os(Linux)) && !DEBUG
    import Async_Broadcast
    import Benchmark
    import Testing
    #if canImport(Async)
        import Async
    #endif

    extension Allocations {

        static let filled: Async.Broadcast<Int> = {
            let broadcast = Async.Broadcast<Int>()
            for element in 0..<128 { broadcast.send(element) }
            return broadcast
        }()

        static let used: Async.Broadcast<Int> = {
            let broadcast = Async.Broadcast<Int>()
            let subscriptions = (0..<128).map { _ in broadcast.subscribe() }
            for subscription in subscriptions { subscription.cancel() }
            return broadcast
        }()

        // CEILING: A new broadcast holds two buffers: its ring of elements and its table of subscribers.
        @Test
        func `Async.Broadcast.init(bufferCapacity:onLoss:) holds its two buffers`() {
            Self.record("Async.Broadcast.init(bufferCapacity:onLoss:)", expected: 2) {
                Benchmark.consume(Async.Broadcast<Int>())
            }
        }

        @Test
        func `Async.Broadcast.send(_:) into a filled ring makes no allocation`() {
            Self.record("Async.Broadcast.send(_:)", expected: 0) {
                Benchmark.consume(Self.filled.send(1))
            }
        }

        @Test
        func `Async.Broadcast.subscribe() into a table with room makes no allocation`() {
            Self.record("Async.Broadcast.subscribe()", expected: 0) {
                Benchmark.consume(Self.used.subscribe())
            }
        }
    }
#endif
