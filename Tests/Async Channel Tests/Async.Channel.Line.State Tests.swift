#if Deque
    import Async
    import Async_Waiter
    import Ownership
    import Testing

    @testable import Async_Channel

    @Suite(.timeLimit(.minutes(1))) struct `Async.Channel.Line.State Tests` {

        @Test func `a receiver cancelled but not yet taken out is passed over, and the element is kept`() async {
            typealias Line = Async.Channel<Int, Never>.Line
            var state = Line.State(limit: .none, isMeasured: false)
            let flag = Async.Waiter.Flag()
            let slot = Ownership.Slot<Int>()
            let delivery = await withCheckedContinuation { (continuation: CheckedContinuation<Line.Delivery, Never>) in
                let entry = Async.Waiter.Entry(continuation: Async.Continuation(continuation), flag: flag, metadata: slot)
                switch state.ask(entry) {
                case .done(let delivery, let wakes):
                    wakes.run()
                    continuation.resume(returning: delivery)

                case .waits(let wakes): wakes.run()
                }
                flag.cancel()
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
