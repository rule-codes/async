#if Clock
    import Async
    import Async_Promise
    import Async_Stream
    import Clock_Concurrency
    import Synchronization
    import Testing

    private final class Meeting: Clock.Nonsending, Sendable {
        let arrived = Atomic(0)
        let both = Async.Gate()
        let base = Swift::ContinuousClock()

        var now: Swift::ContinuousClock.Instant { base.now }

        func sleep(until deadline: Swift::ContinuousClock.Instant, tolerance: Swift.Duration?) async throws {
            if arrived.add(1, ordering: .relaxed).newValue == 2 { both.open() }
            await both.wait()
        }
    }

    extension `Async.Stream Tests`.`Async streams preserve values across composed operations` {
        @Suite struct `Stream operations serve overlapping calls of next` {}
    }

    extension `Async.Stream Tests`.`Async streams preserve values across composed operations`
        .`Stream operations serve overlapping calls of next`
    {
        @Test(.timeLimit(.minutes(1)))
        func `Timer fires once for two overlapping calls`() async {
            let iterator = Async.Stream<Void>.timer(after: .seconds(1), clock: Meeting()).makeAsyncIterator()
            async let first = iterator.next()
            async let second = iterator.next()
            let fired: [Void?] = await [first, second]
            #expect(fired.filter { $0 != nil }.count == 1)
        }

        @Test(.timeLimit(.minutes(1)))
        func `Timer with value fires once for two overlapping calls`() async {
            let iterator = Async.Stream<Int>.timer(after: .seconds(1), value: 7, clock: Meeting()).makeAsyncIterator()
            async let first = iterator.next()
            async let second = iterator.next()
            let fired = await [first, second].compactMap { $0 }
            #expect(fired == [7])
        }

        @Test(.timeLimit(.minutes(1)))
        func `Last gives the last element to one of two overlapping calls`() async {
            let iterator = Async.Stream.from([1, 2, 3]).last().makeAsyncIterator()
            async let first = iterator.next()
            async let second = iterator.next()
            let values = await [first, second].compactMap { $0 }
            #expect(values == [3])
        }

        @Test(.timeLimit(.minutes(1)))
        func `Drop while keeps every element after the first kept one`() async {
            let iterator = Async.Stream.from([1, 2, 3, 4]).drop.while { $0 < 3 }.makeAsyncIterator()
            async let first = iterator.next()
            async let second = iterator.next()
            async let third = iterator.next()
            let values = await [first, second, third].compactMap { $0 }
            #expect(values.sorted() == [3, 4])
        }

        @Test(.timeLimit(.minutes(1)))
        func `Prefix while gives nothing after the first failing element`() async {
            let iterator = Async.Stream.from([1, 2, 3, 1]).prefix.while { $0 < 3 }.makeAsyncIterator()
            async let first = iterator.next()
            async let second = iterator.next()
            async let third = iterator.next()
            async let fourth = iterator.next()
            let values = await [first, second, third, fourth].compactMap { $0 }
            #expect(values.sorted() == [1, 2])
        }

        @Test(.timeLimit(.minutes(1)))
        func `Transduce completes once for overlapping calls`() async {
            let transducer = Async.Stream<Int>.Transducer<Int, Int>(
                initial: { 0 },
                step: { element, total in
                    total += element
                    return []
                },
                complete: { total in [total] }
            )
            let iterator = Async.Stream.from([1, 2]).transduce(with: transducer).makeAsyncIterator()
            async let first = iterator.next()
            async let second = iterator.next()
            let values = await [first, second].compactMap { $0 }
            #expect(values == [3])
        }

        @Test(.timeLimit(.minutes(1)))
        func `Unfold steps from each state once`() async {
            let iterator = Async.Stream<Int>.unfold(0) { state in
                state < 3 ? (state, state + 1) : nil
            }.makeAsyncIterator()
            async let first = iterator.next()
            async let second = iterator.next()
            async let third = iterator.next()
            let values = await [first, second, third].compactMap { $0 }
            #expect(values.sorted() == [0, 1, 2])
        }

        @Test(.timeLimit(.minutes(1)))
        func `Flat map loses no inner stream`() async {
            let iterator = Async.Stream.from([1, 2]).map.flat { Async.Stream.just($0) }.makeAsyncIterator()
            async let first = iterator.next()
            async let second = iterator.next()
            async let third = iterator.next()
            let values = await [first, second, third].compactMap { $0 }
            #expect(values.sorted() == [1, 2])
        }

        @Test(.timeLimit(.minutes(1)))
        func `Concat gives each element once to overlapping calls`() async {
            let iterator = Async.Stream.concat(Async.Stream.from([1, 2]), Async.Stream.from([3])).makeAsyncIterator()
            async let first = iterator.next()
            async let second = iterator.next()
            async let third = iterator.next()
            async let fourth = iterator.next()
            let values = await [first, second, third, fourth].compactMap { $0 }
            #expect(values.sorted() == [1, 2, 3])
        }
    }
#endif
