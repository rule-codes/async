#if (os(macOS) || os(Linux)) && !DEBUG
    import Async_Broadcast
    import Async_Stream
    import Benchmark
    import Testing
    #if canImport(Async)
        import Async
    #endif

    // CEILING: A stream is a closure that makes its iterator, and keeps what it was made from in one context.
    extension Allocations {

        static let source = Async.Stream<Int>.empty

        static let sink = Async.Broadcast<Int, Never>()

        @Test
        func `Async.Stream.never keeps its context`() {
            Self.record("Async.Stream.never", expected: 1) {
                Benchmark.consume(Async.Stream<Int>.never)
            }
        }

        @Test
        func `Async.Stream.just(_:) keeps its value`() {
            Self.record("Async.Stream.just(_:)", expected: 1) {
                Benchmark.consume(Async.Stream<Int>.just(1))
            }
        }

        @Test
        func `Async.Stream.from(_:) keeps its sequence`() {
            Self.record("Async.Stream.from(_:)", expected: 1) {
                Benchmark.consume(Async.Stream<Int>.from(0..<3))
            }
        }

        @Test
        func `Async.Stream.repeating(_:count:) keeps its value`() {
            Self.record("Async.Stream.repeating(_:count:)", expected: 1) {
                Benchmark.consume(Async.Stream<Int>.repeating(1, count: 3))
            }
        }

        @Test
        func `Async.Stream.generate(_:) keeps its generator`() {
            Self.record("Async.Stream.generate(_:)", expected: 1) {
                Benchmark.consume(Async.Stream<Int>.generate { nil })
            }
        }

        @Test
        func `Async.Stream.unfold(_:_:) keeps its state`() {
            Self.record("Async.Stream.unfold(_:_:)", expected: 1) {
                Benchmark.consume(Async.Stream<Int>.unfold(1) { _ in nil })
            }
        }

        @Test
        func `Async.Stream.filter(_:) keeps its source`() {
            Self.record("Async.Stream.filter(_: (Element) -> Bool)", expected: 1) {
                Benchmark.consume(Self.source.filter { $0 > 0 })
            }
        }

        @Test
        func `Async.Stream.first() keeps its source`() {
            Self.record("Async.Stream.first()", expected: 1) {
                Benchmark.consume(Self.source.first())
            }
        }

        // CEILING: A filter and a prefix of it, each with its own context.
        @Test
        func `Async.Stream.first(where:) keeps two sources`() {
            Self.record("Async.Stream.first(where:)", expected: 2) {
                Benchmark.consume(Self.source.first { $0 > 0 })
            }
        }

        @Test
        func `Async.Stream.last() keeps its source`() {
            Self.record("Async.Stream.last()", expected: 1) {
                Benchmark.consume(Self.source.last())
            }
        }

        // CEILING: A filter and the last of it, each with its own context.
        @Test
        func `Async.Stream.last(where:) keeps two sources`() {
            Self.record("Async.Stream.last(where:)", expected: 2) {
                Benchmark.consume(Self.source.last { $0 > 0 })
            }
        }

        @Test
        func `Async.Stream.scan(_:_:) keeps its source`() {
            Self.record("Async.Stream.scan(_:_:)", expected: 1) {
                Benchmark.consume(Self.source.scan(0) { sum, element in sum + element })
            }
        }

        // CEILING: A task and its closure, run to its end; 4 to 6 over 200 runs.
        @Test
        func `Async.Stream.forward(to:) holds its task`() {
            Self.record("Async.Stream.forward(to:)", expected: 6) {
                Benchmark.consume(await Self.source.forward(to: Self.sink).value)
            }
        }

        // CEILING: A broadcast and a forwarding task, which runs while the count reads the whole
        // process on Linux: 8 to 16 over 200 runs, but for three at about 60.
        @Test
        func `Async.Stream.share() holds its broadcast`() {
            Self.record("Async.Stream.share()", expected: 16) { () async in
                Benchmark.consume(Self.source.share())
            }
        }

        // CEILING: A ring, a connection and a forwarding task, which runs while the count reads the
        // whole process on Linux: 8 to 16 over 200 runs.
        @Test
        func `Async.Stream.replay(bufferSize:) holds its ring`() {
            Self.record("Async.Stream.replay(bufferSize:)", expected: 16) { () async in
                Benchmark.consume(Self.source.replay(bufferSize: 1))
            }
        }
    }
#endif
