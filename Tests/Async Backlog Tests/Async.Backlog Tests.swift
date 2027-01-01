#if Semaphore
    import Async
    import Async_Backlog
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite(.hang)
    struct `Async.Backlog Tests` {
        actor Counted {
            var now = 0
            var most = 0
            var done = 0
            var waiting: [CheckedContinuation<Void, Never>] = []

            func begin() async {
                now += 1
                most = max(most, now)
                guard most < 3 else {
                    waiting.forEach { $0.resume() }
                    waiting = []
                    return
                }
                await withCheckedContinuation { waiting.append($0) }
            }

            func end() {
                now -= 1
                done += 1
            }
        }

        @Test func `a burst of work runs at most the bound at the same time, and none is dropped`() async {
            let backlog = Async.Backlog(bound: 3)
            let counted = Counted()
            for _ in 0..<40 {
                await backlog.add {
                    await counted.begin()
                    await counted.end()
                }
            }
            await backlog.drained()
            #expect(await counted.done == 40)
            #expect(await counted.most == 3)
        }
    }
#endif
