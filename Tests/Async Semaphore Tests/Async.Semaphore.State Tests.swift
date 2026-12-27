#if Semaphore
    import Async
    import Async_Continuation
    import Async_Waiter
    import Lock
    import Queue
    import Testing

    @testable import Async_Semaphore

    @Suite
    struct `Async.Semaphore.State Tests` {

        static func error(
            ending reason: Async.Waiter.Flag.Reason?,
            afterShutdown: Bool = false
        ) -> (error: Async.Semaphore.Error?, cancellations: UInt64, timeouts: UInt64) {
            var state = Async.Semaphore.State(capacity: 1)
            if afterShutdown { _ = state.lifecycle.shutdown.begin() }
            let error: Async.Semaphore.Error? =
                switch state.outcome(of: reason) {
                case .success: nil
                case .failure(let error): error
                }
            return (error, UInt64(state.metrics.cancellations), UInt64(state.metrics.timeouts))
        }

        static func waiter(
            of semaphore: Async.Semaphore,
            ending reason: Async.Waiter.Flag.Reason?
        ) -> Task<Async.Semaphore.Error?, Never> {
            Task.immediate {
                let flag = Async.Waiter.Flag()
                switch reason {
                case .cancelled: flag.cancel()
                case .timedOut: flag.timeout()
                case nil: break
                }
                let outcome: Async.Semaphore.Outcome = await withCheckedContinuation { continuation in
                    semaphore._state.withLock { state in
                        state.waiters.enqueue(Async.Waiter.Entry(continuation: Async.Continuation(continuation), flag: flag))
                    }
                }
                switch outcome {
                case .success: return nil
                case .failure(let error): return error
                }
            }
        }

        @Test
        func `a wait ends with its own reason, and counts it`() {
            #expect(Self.error(ending: nil) == (nil, 0, 0))
            #expect(Self.error(ending: .cancelled) == (.cancelled, 1, 0))
            #expect(Self.error(ending: .timedOut) == (.timeout, 0, 1))
        }

        @Test
        func `after shutdown a wait ends by shutdown, whatever its own reason`() {
            #expect(Self.error(ending: .cancelled, afterShutdown: true) == (.shutdown, 0, 0))
            #expect(Self.error(ending: .timedOut, afterShutdown: true) == (.shutdown, 0, 0))
        }

        @Test(.timeLimit(.minutes(1)))
        func `a signal passes over a wait that ended and gives the permit to the next one`() async throws {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let semaphore = Async.Semaphore(capacity: 1)
            try await semaphore.wait()
            let cancelled = Self.waiter(of: semaphore, ending: .cancelled)
            let next = Self.waiter(of: semaphore, ending: nil)

            semaphore.signal()

            #expect(await cancelled.value == .cancelled)
            #expect(await next.value == nil)
            #expect(semaphore.metrics.waiters == 0)
            #expect(semaphore.metrics.outstanding == 1)
        }

        @Test(.timeLimit(.minutes(1)))
        func `a signal that finds only waits that ended keeps the permit free`() async throws {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let semaphore = Async.Semaphore(capacity: 1)
            try await semaphore.wait()
            let late = Self.waiter(of: semaphore, ending: .timedOut)

            semaphore.signal()

            #expect(await late.value == .timeout)
            #expect(semaphore.metrics.waiters == 0)
            #expect(semaphore.metrics.outstanding == 0)
            try await semaphore.wait()
            #expect(semaphore.metrics.outstanding == 1)
        }

        @Test(.timeLimit(.minutes(1)))
        func `a wait looks again before it suspends`() async throws {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let semaphore = Async.Semaphore(capacity: 1)
            try await semaphore.suspendForPermit(Async.Waiter.Flag())
            #expect(semaphore.metrics.outstanding == 1)

            let late = Async.Waiter.Flag()
            late.timeout()
            await #expect(throws: Async.Semaphore.Error.timeout) { try await semaphore.suspendForPermit(late) }

            semaphore.shutdown()
            await #expect(throws: Async.Semaphore.Error.shutdown) { try await semaphore.suspendForPermit(Async.Waiter.Flag()) }
            #expect(semaphore.metrics.waiters == 0)
        }
    }
#endif
