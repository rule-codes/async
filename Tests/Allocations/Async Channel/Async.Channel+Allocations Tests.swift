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
    }
#endif
