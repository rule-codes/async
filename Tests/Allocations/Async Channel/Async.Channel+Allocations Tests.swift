#if (os(macOS) || os(Linux)) && !DEBUG
    import Async_Channel
    import Benchmark
    import Testing
    #if canImport(Async)
        import Async
    #endif

    extension Allocations {

        // CEILING: A channel holds its line and the line's queues of kept values and waiting senders.
        @Test
        func `Async.Channel.ends(capacity:) holds its line`() {
            Self.record("Async.Channel.ends(capacity:)", expected: 5) {
                Benchmark.consume(Async.Channel<Int, CancellationError>.ends(capacity: 1))
            }
        }

        // CEILING: A channel holds its line and the line's queues of kept values and waiting senders.
        @Test
        func `Async.Channel.unbounded() holds its line`() {
            Self.record("Async.Channel.unbounded()", expected: 5) {
                Benchmark.consume(Async.Channel<Int, CancellationError>.unbounded())
            }
        }

        // CEILING: A reader that waits holds a slot for its element, a flag for its cancellation and a place in the line; the rest is the task that sends to it.
        @Test(.timeLimit(.minutes(1)))
        func `Async.Channel.Receiver.Shared.next() waits in line`() async {
            let ends = Async.Channel<Int, Never>.unbounded()
            let sender = ends.sender
            let receiver = ends.receiver.share()
            await Self.record("Async.Channel.Receiver.Shared.next()", expected: 10) {
                await withTaskGroup(of: Void.self) { group in
                    group.addTask { Benchmark.consume(sender.push(1)) }
                    do throws(Async.Channel<Int, Never>.Interruption) {
                        Benchmark.consume(try await receiver.next())
                    } catch {
                        Benchmark.consume(error)
                    }
                }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Async.Channel hands values over without an allocation`() async {
            let ends = Async.Channel<Int, Never>.ends(capacity: 8)
            let sender = ends.sender
            var receiver = ends.receiver
            for _ in 0..<8 { Benchmark.consume(sender.offer(0)) }
            while receiver.poll() != nil {}
            Self.record("Async.Channel.Sender.offer(_:)", expected: 0) { Benchmark.consume(sender.offer(1)) }
            Self.record("Async.Channel.Sender.push(_:)", expected: 0) { Benchmark.consume(sender.push(2)) }
            await Self.record("Async.Channel.Sender.send(_:)", expected: 0) { Benchmark.consume(await sender.send(3)) }
            Self.record("Async.Channel.Receiver.poll()", expected: 0) { Benchmark.consume(receiver.poll()) }
            await Self.record("Async.Channel.Receiver.next()", expected: 0) {
                do throws(Async.Channel<Int, Never>.Interruption) {
                    Benchmark.consume(try await receiver.next())
                } catch {
                    Benchmark.consume(error)
                }
            }
        }
    }
#endif
