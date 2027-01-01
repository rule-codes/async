#if Deque
    import Async
    import Async_Test_Support
    import Async_Waiter
    import Ownership
    import Synchronization
    import Standard_Library_Extensions_Test_Support
    import Testing

    @testable import Async_Channel

    @Suite(.hang) struct `Async.Channel.Line.State Tests` {

        @Test func `a receiver cancelled but not yet taken out is passed over, and the element is kept`() async {
            var state = Line.State(limit: .none, isMeasured: false)
            let asker = Line.Asker()
            let delivery = await withCheckedContinuation { (continuation: CheckedContinuation<Line.Delivery, Never>) in
                switch state.ask(Line.Request(continuation: Async.Continuation(continuation), asker: asker)) {
                case .done(let delivery, let wakes):
                    wakes.run()
                    continuation.resume(returning: delivery)

                case .waits(let wakes): wakes.run()
                }
                asker.isCancelled.store(true, ordering: .relaxed)
                var element: Int? = 7
                switch state.admit(&element, size: 1) {
                case .admitted(let wakes): wakes.run()
                case .refused: Issue.record("an element without a limit was refused")
                }
            }
            let isCancelled = if case .cancelled = delivery { true } else { false }
            let isReady = state.isReady
            #expect(isCancelled)
            #expect(isReady)
        }

        private typealias Line = Async.Channel<Int, Never>.Line

        private static func refusal(_ sent: consuming Async.Channel<Int, Never>.Sent) -> Async.Channel<Int, Never>.Refusal? {
            switch sent {
            case .sent: nil
            case .refused(_, let refusal): refusal
            }
        }

        @Test func `a send that is about to wait looks again at the line`() async {
            let line = Line(limit: .count(1))
            #expect(Self.refusal(await line.wait(Ownership.Slot(1), size: 1)) == nil)
            let kept = line.poll()
            #expect(kept == 1)

            let cancelled = Task {
                while !Task.isCancelled { await Async.Test.interleave() }
                return Self.refusal(await line.wait(Ownership.Slot(2), size: 1))
            }
            cancelled.cancel()
            #expect(await cancelled.value == .cancelled)
            #expect(!line.isReady)

            line.abandon()
            #expect(Self.refusal(await line.wait(Ownership.Slot(3), size: 1)) == .closed)
        }

        @Test func `a cancelled task sends and receives nothing`() async {
            let line = Line(limit: .count(1))
            let cancelled = Task {
                while !Task.isCancelled { await Async.Test.interleave() }
                let sent = Self.refusal(await line.send(1))
                let wake = await line.wait()
                let delivery = await line.deliver(to: Line.Asker())
                let isWoken = if case .cancelled = wake { true } else { false }
                let isDelivered = if case .cancelled = delivery { false } else { true }
                return (sent, isWoken, isDelivered)
            }
            cancelled.cancel()
            let (sent, isWoken, isDelivered) = await cancelled.value
            #expect(sent == .cancelled)
            #expect(isWoken)
            #expect(!isDelivered)
        }

        @Test func `a receiver that asks an ended line hears the end`() async {
            let line = Line(limit: .none)
            line.join()
            line.leave(.finished)
            let delivery = await line.deliver(to: Line.Asker())
            let isEnd = if case .end(.finished) = delivery { true } else { false }
            #expect(isEnd)
        }

        @Test func `a receiver that was cancelled hears that, and the others hear the end`() async {
            var state = Line.State(limit: .none, isMeasured: false)
            state.senders = 1
            let ended = Mutex<[Bool]>([])
            let askers = [Line.Asker(), Line.Asker()]
            for asker in askers {
                let continuation = Async.Continuation<Line.Delivery> { delivery in
                    let isEnd = if case .end(.finished) = delivery { true } else { false }
                    ended.withLock { $0.append(isEnd) }
                }
                switch state.ask(Line.Request(continuation: continuation, asker: asker)) {
                case .done: Issue.record("an empty line gave an answer")
                case .waits(let wakes): wakes.run()
                }
            }
            askers[0].isCancelled.store(true, ordering: .relaxed)
            let wakes = state.leave(.finished)
            wakes.run()
            #expect(ended.withLock { $0 } == [false, true])
        }

        @Test func `a receiver that finds an element as it asks lets the next send through`() async {
            let line = Line(limit: .count(1))
            #expect(Self.refusal(line.offer(1)) == nil)
            let waiting = Task.immediate { Self.refusal(await line.wait(Ownership.Slot(2), size: 1)) }
            let asker = Line.Asker()
            let delivery = await line.deliver(to: asker)
            let isElement = if case .element = delivery { true } else { false }
            #expect(isElement)
            let element = asker.take()
            #expect(element == 1)
            #expect(await waiting.value == nil)
        }
    }
#endif
