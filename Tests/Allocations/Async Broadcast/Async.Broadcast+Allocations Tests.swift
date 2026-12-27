#if (os(macOS) || os(Linux)) && !DEBUG
    import Async_Broadcast
    import Benchmark
    import Testing
    #if canImport(Async)
        import Async
    #endif

    extension Allocations {

        static let filled: Async.Broadcast<Int, Never> = {
            let broadcast = Async.Broadcast<Int, Never>()
            for element in 0..<128 { broadcast.send(element) }
            return broadcast
        }()

        static let used: Async.Broadcast<Int, Never> = {
            let broadcast = Async.Broadcast<Int, Never>()
            let subscriptions = (0..<128).map { _ in broadcast.subscribe() }
            for subscription in subscriptions { subscription.cancel() }
            return broadcast
        }()

        // CEILING: A new broadcast holds two buffers: its ring of elements and its table of subscribers.
        @Test
        func `Async.Broadcast.init(replay:bound:onLoss:) holds its two buffers`() {
            Self.record("Async.Broadcast.init(replay:bound:onLoss:)", expected: 2) {
                Benchmark.consume(Async.Broadcast<Int, Never>())
            }
        }

        @Test
        func `Async.Broadcast.send(_:) into a filled ring makes no allocation`() {
            Self.record("Async.Broadcast.send(_:)", expected: 0) {
                Benchmark.consume(Self.filled.send(1))
            }
        }

        // CEILING: A broadcast that starts with a value holds the same two buffers, and the value stands in the first.
        @Test
        func `Async.Broadcast.init(current:bound:onLoss:) holds its two buffers`() {
            Self.record("Async.Broadcast.init(current:bound:onLoss:)", expected: 2) {
                Benchmark.consume(Async.Broadcast<Int, Never>(current: 1))
            }
        }

        // CEILING: A subscription is an object whose end takes the subscriber out, so that one nobody reads any more holds no elements.
        @Test
        func `Async.Broadcast.subscribe() into a table with room makes the subscription only`() {
            Self.record("Async.Broadcast.subscribe()", expected: 1) {
                Benchmark.consume(Self.used.subscribe())
            }
        }

        // CEILING: A subscription is an object whose end takes the subscriber out, so that one nobody reads any more holds no elements.
        @Test
        func `Async.Broadcast.subscribe(bound:) into a table with room makes the subscription only`() {
            Self.record("Async.Broadcast.subscribe(bound:)", expected: 1) {
                Benchmark.consume(Self.used.subscribe(bound: .unbounded))
            }
        }

        @Test
        func `Async.Broadcast.Subscription.makeAsyncIterator() makes no allocation`() {
            let subscription = Self.used.subscribe()
            Self.record("Async.Broadcast.Subscription.makeAsyncIterator()", expected: 0) {
                Benchmark.consume(subscription.makeAsyncIterator())
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Async.Broadcast.Subscription.Iterator.next() reads an element that is there without an allocation`() async {
            let broadcast = Async.Broadcast<Int, Never>()
            var iterator = broadcast.subscribe().makeAsyncIterator()
            await Self.record("Async.Broadcast.Subscription.Iterator.next()", expected: 0) {
                broadcast.send(1)
                do throws(Async.Broadcast<Int, Never>.Interruption) {
                    Benchmark.consume(try await iterator.next())
                } catch {
                    Benchmark.consume(error)
                }
            }
        }
    }
#endif
