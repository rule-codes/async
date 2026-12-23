#if (os(macOS) || os(Linux)) && !DEBUG
    import Async_Waiter
    import Benchmark
    import Testing
    #if canImport(Async)
        import Async
    #endif

    private func entry() -> Async.Waiter.Entry<Int, Void> {
        Async.Waiter.Entry(continuation: Async.Continuation { _ in }, flag: Async.Waiter.Flag())
    }

    extension Allocations {

        @Test(.timeLimit(.minutes(1)))
        func `Async.Waiter.Entry.resumption(with:)`() {
            Self.record("Async.Waiter.Entry.resumption(with:)", expected: 0) {
                entry().resumption(with: 1).resume()
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Async.Waiter.Resumption.resume()`() {
            Self.record("Async.Waiter.Resumption.resume()", expected: 0) {
                Async.Waiter.Resumption {}.resume()
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Async.Waiter.Queue.Flagged.init(reason:entry:)`() {
            Self.record("Async.Waiter.Queue.Flagged.init(reason:entry:)", expected: 0) {
                let flagged = Async.Waiter.Queue.Flagged(reason: .cancelled, entry: entry())
                Benchmark.consume(flagged.reason)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Async.Waiter.Queue.Flagged.Split.init(reason:entry:)`() {
            Self.record("Async.Waiter.Queue.Flagged.Split.init(reason:entry:)", expected: 0) {
                let split = Async.Waiter.Queue.Flagged<Int, Void>.Split(reason: .cancelled, entry: entry())
                Benchmark.consume(split.reason)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Async.Waiter.Queue.Flagged.split()`() {
            Self.record("Async.Waiter.Queue.Flagged.split()", expected: 0) {
                let split = Async.Waiter.Queue.Flagged(reason: .cancelled, entry: entry()).split()
                Benchmark.consume(split.reason)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Async.Waiter.Queue.Flagged.resumption(resolving:)`() {
            Self.record("Async.Waiter.Queue.Flagged.resumption(resolving:)", expected: 0) {
                Async.Waiter.Queue.Flagged(reason: .cancelled, entry: entry()).resumption { _ in 1 }.resume()
            }
        }
    }
#endif
