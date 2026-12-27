#if Dictionary
    @testable import Async_Broadcast

    #if canImport(Async_Broadcast)

        import Async
        import Async_Promise
        import Async_Test_Support
        import Testing

        @Suite
        struct `Async.Broadcast.Bound Tests` {
            @Test(arguments: [Async.Broadcast<Int, Never>.Bound.newest(4), .newest(64), .unbounded])
            func `A slow subscriber loses by its own bound and a fast one beside it loses nothing`(_ bound: Async.Broadcast<Int, Never>.Bound) async throws {
                let broadcast = Async.Broadcast<Int, Never>(bound: .newest(2))
                let slow = broadcast.subscribe(bound: bound)
                let fast = broadcast.subscribe()
                var iterator = fast.makeAsyncIterator()
                for element in 0..<100 {
                    broadcast.send(element)
                    #expect(try await iterator.next() == element)
                }
                broadcast.finish()

                let kept: Int =
                    switch bound {
                    case .newest(let count): Int(clamping: count)
                    case .unbounded: 100
                    }
                #expect(try await slow.reduce(into: []) { $0.append($1) } == Array((100 - kept)..<100))
                #expect(try await iterator.next() == nil)
            }

            @Test
            func `A subscriber bound to no element gets only what is sent while it waits`() async throws {
                // SAFETY: a deinit or a loss is told synchronously from any thread, so an actor cannot hold it.
                let dropped = Lock(0)
                let broadcast = Async.Broadcast<Int, Never>(bound: .newest(0)) { loss in
                    dropped.withLock { $0 += Int(clamping: loss.droppedCount) }
                }
                let subscription = broadcast.subscribe()
                broadcast.send(1)
                broadcast.send(2)
                #expect(dropped.withLock { $0 } == 2)
                let waiting = Self.reader(of: subscription)
                broadcast.send(3)
                #expect(try await waiting.value == 3)
                #expect(dropped.withLock { $0 } == 2)
            }

            static func reader(of subscription: Async.Broadcast<Int, Never>.Subscription) -> Task<Int?, any Swift.Error> {
                Task.immediate {
                    var iterator = subscription.makeAsyncIterator()
                    return try await iterator.next()
                }
            }

            @Test(.timeLimit(.minutes(1)))
            func `Tasks that read one subscription at the same time each get the next element in turn`() async throws {
                let broadcast = Async.Broadcast<Int, Never>()
                let subscription = broadcast.subscribe()
                let readers = (0..<4).map { _ in Self.reader(of: subscription) }
                for element in 1...4 { broadcast.send(element) }
                for (reader, element) in zip(readers, 1...4) { #expect(try await reader.value == element) }
            }

            @Test(.timeLimit(.minutes(1)), arguments: 0..<3)
            func `Cancelling one of the tasks that read a subscription ends that one only`(place: Int) async throws {
                let broadcast = Async.Broadcast<Int, Never>()
                let subscription = broadcast.subscribe()
                var readers = (0..<3).map { _ in Self.reader(of: subscription) }
                let cancelled = readers.remove(at: place)
                cancelled.cancel()
                await #expect(throws: Async.Broadcast<Int, Never>.Interruption.cancelled) { try await cancelled.value }
                broadcast.send(1)
                broadcast.send(2)
                #expect(try await readers[0].value == 1)
                #expect(try await readers[1].value == 2)
            }

            @Test(.timeLimit(.minutes(1)), arguments: [false, true])
            func `An end reaches every task that waits on one subscription`(isCancelled: Bool) async throws {
                let broadcast = Async.Broadcast<Int, Never>()
                let subscription = broadcast.subscribe()
                let readers = (0..<3).map { _ in Self.reader(of: subscription) }
                if isCancelled { subscription.cancel() } else { broadcast.finish() }
                for reader in readers { #expect(try await reader.value == nil) }
            }

            @Test(.timeLimit(.minutes(1)))
            func `An end of one subscription leaves the tasks that wait on another`() async throws {
                let broadcast = Async.Broadcast<Int, Never>()
                let (ended, kept) = (broadcast.subscribe(), broadcast.subscribe())
                let leaving = (0..<2).map { _ in Self.reader(of: ended) }
                let staying = (0..<2).map { _ in Self.reader(of: kept) }
                ended.cancel()
                for reader in leaving { #expect(try await reader.value == nil) }
                for element in 1...2 { broadcast.send(element) }
                for (reader, element) in zip(staying, 1...2) { #expect(try await reader.value == element) }
            }

            @Test(.timeLimit(.minutes(1)))
            func `A read that is about to wait looks again at the broadcast`() async throws {
                typealias Iterator = Async.Broadcast<Int, Never>.Subscription.Iterator
                let broadcast = Async.Broadcast<Int, Never>()
                let subscription = broadcast.subscribe()
                let id = subscription.membership.id
                broadcast.send(1)
                let outcome = await Iterator.wait(in: broadcast, for: id, as: 1)
                let isElement = if case .element(1) = outcome { true } else { false }
                #expect(isElement)

                let cancelled = Task {
                    while !Task.isCancelled { await Async.Test.interleave() }
                    var iterator = subscription.makeAsyncIterator()
                    return try await iterator.next()
                }
                cancelled.cancel()
                await #expect(throws: Async.Broadcast<Int, Never>.Interruption.cancelled) { try await cancelled.value }

                subscription.cancel()
                var iterator = subscription.makeAsyncIterator()
                #expect(try await iterator.next() == nil)
            }

            @Test
            func `One subscriber that has read every element leaves none held`() async throws {
                let broadcast = Async.Broadcast<Token, Never>(bound: .unbounded)
                let living = Tally()
                var iterator = broadcast.subscribe().makeAsyncIterator()
                for _ in 0..<10 { broadcast.send(Token(living)) }
                for _ in 0..<10 { _ = try await iterator.next() }
                #expect(living.value == 0)
            }

            @Test
            func `Only the bounded subscriber is reported to have lost elements`() async throws {
                // SAFETY: a deinit or a loss is told synchronously from any thread, so an actor cannot hold it.
                let losses = Lock<[Async.Broadcast<Int, Never>.Loss]>([])
                let broadcast = Async.Broadcast<Int, Never>(bound: .unbounded) { loss in losses.withLock { $0.append(loss) } }
                let whole = broadcast.subscribe()
                let bounded = broadcast.subscribe(bound: .newest(3))
                for element in 0..<10 { broadcast.send(element) }
                broadcast.finish()

                #expect(try await whole.reduce(into: []) { $0.append($1) } == Array(0..<10))
                #expect(try await bounded.reduce(into: []) { $0.append($1) } == [7, 8, 9])
                let events = losses.withLock { $0 }
                #expect(Set(events.map(\.subscriberID)).count == 1)
                #expect(events.reduce(0) { $0 + Int(clamping: $1.droppedCount) } == 7)
            }

            @Test
            func `An element is released once every subscriber has read it`() async throws {
                let broadcast = Async.Broadcast<Token, Never>(bound: .unbounded)
                let living = Tally()
                let first = broadcast.subscribe()
                let second = broadcast.subscribe()
                for _ in 0..<10 { broadcast.send(Token(living)) }
                #expect(living.value == 10)

                var one = first.makeAsyncIterator()
                var two = second.makeAsyncIterator()
                for _ in 0..<10 { _ = try await one.next() }
                #expect(living.value == 10)
                for _ in 0..<10 { _ = try await two.next() }
                #expect(living.value == 0)
            }

            @Test
            func `A subscriber that is cancelled or let go holds no elements`() {
                let broadcast = Async.Broadcast<Token, Never>(bound: .unbounded)
                let living = Tally()
                let cancelled = broadcast.subscribe()
                var dropped: Async.Broadcast<Token, Never>.Subscription? = broadcast.subscribe()
                #expect(dropped != nil)
                for _ in 0..<10 { broadcast.send(Token(living)) }
                cancelled.cancel()
                #expect(living.value == 10)
                dropped = nil
                #expect(living.value == 0)

                broadcast.send(Token(living))
                #expect(living.value == 0)
            }

            @Test
            func `Sends from many tasks reach every unbounded subscriber once and in one order`() async throws {
                let broadcast = Async.Broadcast<Int, Never>(bound: .unbounded)
                let readers = (0..<4).map { _ in
                    let subscription = broadcast.subscribe()
                    return Task { try await subscription.reduce(into: []) { $0.append($1) } }
                }
                await withTaskGroup(of: Void.self) { group in
                    for sender in 0..<8 {
                        group.addTask { for element in 0..<250 { broadcast.send(sender * 250 + element) } }
                    }
                }
                broadcast.finish()

                let orders = try await [readers[0].value, readers[1].value, readers[2].value, readers[3].value]
                #expect(orders.allSatisfy { $0 == orders[0] })
                #expect(orders[0].sorted() == Array(0..<2_000))
                for sender in 0..<8 {
                    let own = orders[0].filter { $0 / 250 == sender }
                    #expect(own == own.sorted())
                }
            }
        }

        private final class Tally: Sendable {
            // SAFETY: a deinit or a loss is told synchronously from any thread, so an actor cannot hold it.
            let count = Lock(0)

            var value: Int { count.withLock { $0 } }
        }

        private final class Token: Sendable {
            let living: Tally

            init(_ living: Tally) {
                self.living = living
                living.count.withLock { $0 += 1 }
            }

            deinit { living.count.withLock { $0 -= 1 } }
        }
    #endif
#endif
