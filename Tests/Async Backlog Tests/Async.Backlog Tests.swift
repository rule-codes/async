#if Semaphore
    import Async
    import Async_Backlog
    import Testing

    @Suite(.timeLimit(.minutes(1)))
    struct `Async.Backlog Tests` {
        actor Counted {
            var now = 0
            var most = 0
            var done = 0

            func begin() {
                now += 1
                most = max(most, now)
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
                    do {
                        try await Task.sleep(for: .milliseconds(2))
                    } catch {}
                    await counted.end()
                }
            }
            await backlog.drained()
            #expect(await counted.done == 40)
            #expect(await counted.most <= 3)
            #expect(await counted.most > 1)
        }
    }
#endif
