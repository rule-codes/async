#if Clock
    import Async
    import Async_Broadcast
    import Async_Promise
    import Async_Stream
    import Clock_Concurrency
    import Testing

    private actor Steps {
        var taken = 0
    }

    extension Steps {
        func take() -> Int {
            taken += 1
            return taken
        }
    }

    private func collected<Element: Sendable>(_ stream: Async.Stream<Element>) async -> [Element] {
        var elements: [Element] = []
        for await element in stream { elements.append(element) }
        return elements
    }

    private func single(_ element: Int, thenOpening gate: Async.Gate) -> Async.Stream<Int> {
        let steps = Steps()
        return .generate {
            if await steps.take() == 1 { return element }
            gate.open()
            return nil
        }
    }

    private func numbers(upTo last: Int, after gate: Async.Gate) -> Async.Stream<Int> {
        let steps = Steps()
        return .generate {
            await gate.wait()
            let step = await steps.take()
            return step <= last ? step : nil
        }
    }

    extension `Async.Stream Tests`.`Async streams preserve values across composed operations`
        .`Stream operations preserve their basic behavior`
    {

        @Test(.timeLimit(.minutes(1)))
        func `Buffer count gives full batches and then what is left`() async {
            #expect(await collected(Async.Stream.from([1, 2, 3, 4, 5]).buffer.count(2)) == [[1, 2], [3, 4], [5]])
            #expect(await collected(Async.Stream.from([1, 2]).buffer.count(2)) == [[1, 2]])
            #expect(await collected(Async.Stream.from([1, 2]).buffer.count(0)) == [[1], [2]])
        }

        @Test(.timeLimit(.minutes(1)))
        func `Buffer window gives a batch as soon as it is full`() async {
            let batches = await collected(Async.Stream.from([1, 2, 3, 4, 5]).buffer.window(count: 2, time: .seconds(3_600)))
            #expect(batches == [[1, 2], [3, 4], [5]])
        }

        @Test(.timeLimit(.minutes(1)))
        func `Latest from pairs each element with the newest of the other stream`() async {
            let gate = Async.Gate()
            let paired = numbers(upTo: 3, after: gate).latest.from(single(10, thenOpening: gate)) { $0 * $1 }
            #expect(await collected(paired) == [10, 20, 30])
        }

        @Test(.timeLimit(.minutes(1)))
        func `Latest from gives nothing while the other stream has given nothing`() async {
            #expect(await collected(Async.Stream.from([1, 2]).latest.from(Async.Stream<Int>.never) { $0 + $1 }).isEmpty)
        }

        @Test(.timeLimit(.minutes(1)))
        func `Sample gives the newest element at each trigger`() async {
            let gate = Async.Gate()
            let sampled = single(7, thenOpening: gate).sample.on(numbers(upTo: 2, after: gate))
            #expect(await collected(sampled) == [7, 7])
        }

        @Test(.timeLimit(.minutes(1)))
        func `An asynchronous flat map gives every inner stream in order`() async {
            let flat = Async.Stream.from([1, 2]).map.flat { (n: Int) async -> Async.Stream<Int> in .from([n, n * 10]) }
            #expect(await collected(flat) == [1, 10, 2, 20])
        }

        @Test(.timeLimit(.minutes(1)))
        func `An asynchronous flat map to the latest gives the last inner stream whole`() async {
            let latest = Async.Stream.from([42]).map.flat.latest { (n: Int) async -> Async.Stream<Int> in .from([n, n * 2]) }
            #expect(await collected(latest) == [42, 84])
        }

        @Test(.timeLimit(.minutes(1)))
        func `Timeout gives elements that come in time and ends when none does`() async {
            #expect(await collected(Async.Stream.from([1, 2]).timeout(.seconds(3_600))) == [1, 2])
            #expect(await collected(Async.Stream<Int>.never.timeout(.seconds(3_600), clock: Clock.Immediate())).isEmpty)
        }

        @Test(.timeLimit(.minutes(1)))
        func `A forwarded stream reaches each stream made from the broadcast, and ends it`() async {
            let broadcast = Async.Broadcast<Int, Never>()
            let first = Async.Stream(from: broadcast).makeAsyncIterator()
            let second = Async.Stream(from: broadcast.subscribe())

            await Async.Stream.from([1, 2, 3]).forward(to: broadcast).value

            var received: [Int] = []
            while let element = await first.next() { received.append(element) }
            #expect(received == [1, 2, 3])
            #expect(await collected(second) == [1, 2, 3])
        }
    }
#endif
