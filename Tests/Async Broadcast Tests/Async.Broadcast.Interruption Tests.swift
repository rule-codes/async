#if Dictionary
    import Async_Broadcast

    #if canImport(Async_Broadcast)

        import Async
        import Async_Promise
        import Async_Test_Support
        import Testing

        @Suite
        struct `Async.Broadcast.Interruption Tests` {
            typealias Broadcast = Async.Broadcast<Int, Refusal>

            @Test
            func `A failure comes after the elements a subscriber still had, once, and then the end`() async throws {
                let broadcast = Broadcast()
                let before = broadcast.subscribe()
                broadcast.send(1)
                let between = broadcast.subscribe()
                broadcast.send(2)
                broadcast.fail(Refusal(code: 7))
                let after = broadcast.subscribe()

                for (subscription, expected) in [(before, [1, 2]), (between, [2]), (after, [])] {
                    var iterator = subscription.makeAsyncIterator()
                    for element in expected { #expect(try await iterator.next() == element) }
                    await #expect(throws: Broadcast.Interruption.failed(Refusal(code: 7))) { try await subscription.first { _ in true } }
                    #expect(try await iterator.next() == nil)
                }
            }

            @Test
            func `The end comes to subscribers from before, between and after the elements`() async throws {
                let broadcast = Broadcast()
                let before = broadcast.subscribe()
                broadcast.send(1)
                let between = broadcast.subscribe()
                broadcast.send(2)
                broadcast.finish()
                let after = broadcast.subscribe()

                #expect(try await before.reduce(into: []) { $0.append($1) } == [1, 2])
                #expect(try await between.reduce(into: []) { $0.append($1) } == [2])
                #expect(try await after.reduce(into: []) { $0.append($1) } == [])
            }

            @Test
            func `Subscribers that wait get the failure`() async throws {
                let broadcast = Broadcast()
                let tasks = (0..<8).map { _ in
                    let subscription = broadcast.subscribe()
                    return Task {
                        var iterator = subscription.makeAsyncIterator()
                        var failures: [Broadcast.Interruption] = []
                        while failures.isEmpty {
                            do throws(Broadcast.Interruption) {
                                guard try await iterator.next() != nil else { break }
                            } catch { failures.append(error) }
                        }
                        return (failures, try await iterator.next())
                    }
                }
                await Async.Test.interleave(50)
                broadcast.fail(Refusal(code: 1))

                for task in tasks {
                    let (failures, next) = try await task.value
                    #expect(failures == [.failed(Refusal(code: 1))])
                    #expect(next == nil)
                }
            }

            @Test
            func `The first end stands and nothing is sent after it`() async throws {
                let finished = Broadcast()
                let subscription = finished.subscribe()
                finished.finish()
                finished.fail(Refusal(code: 1))
                finished.send(1)
                #expect(try await subscription.reduce(into: []) { $0.append($1) } == [])

                let failed = Broadcast()
                let other = failed.subscribe()
                failed.fail(Refusal(code: 1))
                failed.finish()
                failed.fail(Refusal(code: 2))
                #expect(failed.isFinished)
                await #expect(throws: Broadcast.Interruption.failed(Refusal(code: 1))) { try await other.first { _ in true } }
            }

            @Test
            func `A wait that is cancelled leaves the subscriber its elements and the failure`() async throws {
                let broadcast = Broadcast()
                let subscription = broadcast.subscribe()
                let other = broadcast.subscribe()
                let task = Task {
                    var iterator = subscription.makeAsyncIterator()
                    return try await iterator.next()
                }
                await Async.Test.interleave(50)
                task.cancel()
                await #expect(throws: Broadcast.Interruption.cancelled) { try await task.value }

                broadcast.send(1)
                broadcast.fail(Refusal(code: 3))
                for reader in [subscription, other] {
                    var iterator = reader.makeAsyncIterator()
                    #expect(try await iterator.next() == 1)
                    await #expect(throws: Broadcast.Interruption.failed(Refusal(code: 3))) { try await reader.first { _ in true } }
                }
            }
        }

        struct Refusal: Swift.Error, Hashable {
            let code: Int
        }
    #endif
#endif
