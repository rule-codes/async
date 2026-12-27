#if Deque
    import Async
    import Async_Waiter
    import Synchronization
    import Testing

    @testable import Async_Channel

    @Suite(.timeLimit(.minutes(1))) struct `Async.Channel.Line.State Tests` {

        @Test func `a receiver cancelled but not yet taken out is passed over, and the element is kept`() async {
            typealias Line = Async.Channel<Int, Never>.Line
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
    }
#endif
