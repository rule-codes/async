#if (os(macOS) || os(Linux)) && !DEBUG
    import Async_Semaphore
    import Benchmark
    import Testing
    #if canImport(Async)
        import Async
    #endif

    extension Allocations {

        // CEILING: A semaphore holds its queue of waiters and its own storage.
        @Test(.timeLimit(.minutes(1)))
        func `Async.Semaphore.init(capacity:) holds its queue`() {
            Self.record("Async.Semaphore.init(capacity:)", expected: 2) {
                Benchmark.consume(Async.Semaphore(capacity: 1))
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Async.Semaphore.wait(timeout:clock:) takes a free permit without an allocation`() async {
            let semaphore = Async.Semaphore(capacity: 1)
            await Self.record("Async.Semaphore.wait(timeout:clock:)", expected: 0) {
                do throws(Async.Semaphore.Error) { try await semaphore.wait(timeout: .seconds(60)) } catch { Benchmark.consume(error) }
                semaphore.signal()
            }
        }
    }
#endif
