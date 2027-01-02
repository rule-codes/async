#if Semaphore
    import Async
    import Async_Semaphore
    import Async_Test_Support
    import Either
    import Synchronization
    import Standard_Library_Extensions_Test_Support
    import Testing

    extension Async.Semaphore {
        enum Test {
            @Suite struct `Semaphore operations preserve their basic behavior` {}
            @Suite struct `Semaphore operations preserve boundary behavior` {}
            @Suite struct `Semaphore operations compose with their dependencies` {}
        }
    }

    private final class Counter: Sendable {
        private let _value: Atomic<Int>
        private let _peak: Atomic<Int>

        init(_ initial: Int = 0) {
            self._value = Atomic(initial)
            self._peak = Atomic(initial)
        }
    }

    extension Counter {
        var value: Int { _value.load(ordering: .sequentiallyConsistent) }
        var peak: Int { _peak.load(ordering: .sequentiallyConsistent) }

        func increment() {
            let current = _value.add(1, ordering: .sequentiallyConsistent).newValue
            _peak.max(current, ordering: .sequentiallyConsistent)
        }

        func decrement() {
            _value.subtract(1, ordering: .sequentiallyConsistent)
        }
    }

    private struct Told: Clock {
        let end: AsyncStream<Never>
        let ended: AsyncStream<Never>.Continuation

        var now: Async.Test.Clock.Instant { .init() }
        var minimumResolution: Duration { .zero }

        func sleep(until deadline: Async.Test.Clock.Instant, tolerance: Duration?) async throws {
            for await _ in end {}
            ended.finish()
        }
    }

    private struct Held: Clock {
        let end: AsyncStream<Never>
        let began: AsyncStream<Never>.Continuation

        var now: Async.Test.Clock.Instant { .init() }
        var minimumResolution: Duration { .zero }

        func sleep(until deadline: Async.Test.Clock.Instant, tolerance: Duration?) async throws {
            began.finish()
            for await _ in end {}
        }
    }

    private final class Collector<T: Sendable>: Sendable {
        // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await; no atomic holds a collection.
        private let _values: Mutex<[T]>

        init() { self._values = Mutex([]) }
    }

    extension Collector {
        func append(_ value: T) {
            _values.withLock { $0.append(value) }
        }

        var values: [T] { _values.withLock { $0 } }
        var count: Int { _values.withLock { $0.count } }
    }

    extension Async.Semaphore.Test.`Semaphore operations preserve their basic behavior` {
        @Test(.hang)
        func `Init creates semaphore with correct capacity`() {
            let semaphore = Async.Semaphore(capacity: 3)
            let metrics = semaphore.metrics
            #expect(metrics.outstanding == 0)
            #expect(metrics.waiters == 0)
            #expect(metrics.acquisitions == 0)
        }

        @Test(.hang)
        func `Wait acquires permit immediately when available`() async throws {
            let semaphore = Async.Semaphore(capacity: 2)
            try await semaphore.wait()
            let metrics = semaphore.metrics
            #expect(metrics.acquisitions == 1)
            #expect(metrics.outstanding == 1)
        }

        @Test(.hang)
        func `Signalling the semaphore releases a permit`() async throws {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let semaphore = Async.Semaphore(capacity: 1)
            try await semaphore.wait()
            semaphore.signal()
            let metrics = semaphore.metrics
            #expect(metrics.acquisitions == 1)
            #expect(metrics.releases == 1)
            #expect(metrics.outstanding == 0)
        }

        @Test(.hang)
        func `Multiple acquires up to capacity succeed immediately`() async throws {
            let semaphore = Async.Semaphore(capacity: 3)
            try await semaphore.wait()
            try await semaphore.wait()
            try await semaphore.wait()
            let metrics = semaphore.metrics
            #expect(metrics.acquisitions == 3)
            #expect(metrics.outstanding == 3)
        }

        @Test(.hang)
        func `Signal resumes suspended waiter`() async throws {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let semaphore = Async.Semaphore(capacity: 1)
            try await semaphore.wait()

            let resumed = Counter()
            let task = Task.immediate {
                try await semaphore.wait()
                resumed.increment()
            }
            #expect(semaphore.metrics.waiters == 1)

            semaphore.signal()
            try await task.value

            #expect(resumed.value == 1)
            #expect(semaphore.metrics.acquisitions == 2)
        }

        @Test(.hang)
        func `WithPermit acquires and releases`() async throws {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let semaphore = Async.Semaphore(capacity: 1)

            try await semaphore.permit {
                #expect(semaphore.metrics.outstanding == 1)
            }

            #expect(semaphore.metrics.outstanding == 0)
            #expect(semaphore.metrics.acquisitions == 1)
            #expect(semaphore.metrics.releases == 1)
        }

        @Test(.hang)
        func `Metrics track peak outstanding`() async throws {
            let semaphore = Async.Semaphore(capacity: 5)

            try await semaphore.wait()
            try await semaphore.wait()
            try await semaphore.wait()

            #expect(semaphore.metrics.peak == 3)

            semaphore.signal()
            semaphore.signal()

            #expect(semaphore.metrics.peak == 3)
            #expect(semaphore.metrics.outstanding == 1)
        }
    }

    extension Async.Semaphore.Test.`Semaphore operations preserve boundary behavior` {
        @Test(.hang)
        func `Shutdown wakes all waiters`() async throws {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let semaphore = Async.Semaphore(capacity: 1)
            try await semaphore.wait()

            let shutdownCount = Counter()

            await withTaskGroup(of: Void.self) { group in
                for _ in 0..<3 {
                    group.addImmediateTask {
                        do {
                            try await semaphore.wait()
                        } catch {
                            shutdownCount.increment()
                        }
                    }
                }
                #expect(semaphore.metrics.waiters == 3)

                semaphore.shutdown()
            }

            #expect(shutdownCount.value == 3)
        }

        @Test(.hang)
        func `Wait after shutdown throws immediately`() async {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let semaphore = Async.Semaphore(capacity: 1)
            semaphore.shutdown()

            do throws(Async.Semaphore.Error) {
                try await semaphore.wait()
                Issue.record("Expected shutdown error")
            } catch {
                #expect(error == .shutdown)
            }
        }

        @Test(.hang)
        func `Repeated semaphore shutdown preserves its closed state`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let semaphore = Async.Semaphore(capacity: 1)
            semaphore.shutdown()
            semaphore.shutdown()
            #expect(semaphore.isShutdown)
        }

        @Test(.hang)
        func `Cancellation wakes waiter with error`() async throws {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let semaphore = Async.Semaphore(capacity: 1)
            try await semaphore.wait()

            let task = Task.immediate {
                try await semaphore.wait()
            }
            #expect(semaphore.metrics.waiters == 1)

            task.cancel()

            do {
                try await task.value
                Issue.record("Expected cancellation error")
            } catch {

            }
        }

        @Test(.hang)
        func `Semaphore waiting reports a timeout`() async throws {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let semaphore = Async.Semaphore(capacity: 1)
            try await semaphore.wait()

            do throws(Async.Semaphore.Error) {
                try await semaphore.wait(timeout: .milliseconds(50))
                Issue.record("Expected timeout error")
            } catch {
                #expect(error == .timeout)
            }

            #expect(semaphore.metrics.timeouts == 1)
        }

        @Test(.hang)
        func `Wait from an already-cancelled task resolves promptly instead of hanging forever`()
            async throws
        {
            for _ in 0..<30 {
                // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
                let semaphore = Async.Semaphore(capacity: 1)
                try await semaphore.wait()

                let task = Task {

                    await Async.Test.cancelled()
                    try await semaphore.wait()
                }

                task.cancel()

                await #expect(throws: (any Swift.Error).self, "an already-cancelled task's wait() must not suspend indefinitely") {
                    try await task.value
                }
            }
        }

        @Test(.hang)
        func `Cancelling between handler installation and suspension does not orphan the waiter`()
            async throws
        {
            for _ in 0..<30 {
                // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
                let semaphore = Async.Semaphore(capacity: 1)
                try await semaphore.wait()

                let task = Task {
                    try await semaphore.wait()
                }
                task.cancel()

                await #expect(throws: (any Swift.Error).self, "cancelling between handler installation and suspension must not orphan the waiter") {
                    try await task.value
                }
            }
        }
    }

    extension Async.Semaphore.Test.`Semaphore operations compose with their dependencies` {
        @Test(.hang)
        func `FIFO ordering under contention`() async throws {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let semaphore = Async.Semaphore(capacity: 1)
            try await semaphore.wait()

            let order = Collector<Int>()

            await withTaskGroup(of: Void.self) { group in

                for i in 0..<3 {
                    group.addImmediateTask {
                        do {
                            try await semaphore.wait()
                            order.append(i)
                            semaphore.signal()
                        } catch {

                        }
                    }
                    #expect(semaphore.metrics.waiters == i + 1)
                }

                semaphore.signal()
            }

            #expect(order.values == [0, 1, 2])
        }

        @Test(.hang)
        func `Concurrent stress test enforces capacity limit`() async throws {
            let capacity = 3
            let taskCount = 10
            let semaphore = Async.Semaphore(capacity: Cardinal(UInt(capacity)))

            let concurrent = Counter()
            let (full, fill) = AsyncStream.makeStream(of: Never.self)

            await withTaskGroup(of: Void.self) { group in
                for _ in 0..<taskCount {
                    group.addTask {
                        do throws(Async.Semaphore.Error) {
                            try await semaphore.wait()

                            concurrent.increment()

                            if concurrent.peak == capacity { fill.finish() }
                            for await _ in full {}

                            concurrent.decrement()
                            semaphore.signal()
                        } catch {
                            Issue.record("Unexpected error: \(error)")
                        }
                    }
                }
            }

            #expect(concurrent.peak == capacity)
            #expect(semaphore.metrics.acquisitions == UInt64(taskCount))
            #expect(semaphore.metrics.releases == UInt64(taskCount))
        }

        @Test(.hang)
        func `WithPermit holds permit for body duration`() async throws {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let semaphore = Async.Semaphore(capacity: 1)

            let (entered, enter) = AsyncStream.makeStream(of: Never.self)
            let (held, release) = AsyncStream.makeStream(of: Never.self)
            let task = Task {
                try await semaphore.permit {
                    enter.finish()
                    for await _ in held {}
                }
            }

            for await _ in entered {}
            #expect(semaphore.metrics.outstanding == 1)

            release.finish()
            try await task.value

            #expect(semaphore.metrics.outstanding == 0)
        }

        @Test(.hang)
        func `Metrics accuracy after mixed operations`() async throws {
            let semaphore = Async.Semaphore(capacity: 2)

            try await semaphore.wait()
            try await semaphore.wait()

            let cancelTask = Task.immediate {
                try await semaphore.wait()
            }
            #expect(semaphore.metrics.waiters == 1)
            cancelTask.cancel()
            do { try await cancelTask.value } catch {}

            semaphore.signal()
            semaphore.signal()

            let metrics = semaphore.metrics
            #expect(metrics.acquisitions == 2)
            #expect(metrics.releases == 2)
            #expect(metrics.outstanding == 0)
            #expect(metrics.cancellations == 1)
        }
    }

    extension Async.Semaphore.Test.`Semaphore operations preserve boundary behavior` {
        @Test(.hang)
        func `Cancellation ends a wait that has a timeout before the timeout does`() async throws {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let semaphore = Async.Semaphore(capacity: 1)
            try await semaphore.wait()

            let task = Task.immediate {
                try await semaphore.wait(timeout: .seconds(3_600))
            }
            #expect(semaphore.metrics.waiters == 1)
            task.cancel()

            await #expect(throws: Async.Semaphore.Error.cancelled) { try await task.value }
            #expect(semaphore.metrics.waiters == 0)
            #expect(semaphore.metrics.cancellations == 1)
            #expect(semaphore.metrics.timeouts == 0)
        }

        @Test(.hang)
        func `A semaphore without permits gives one for each signal`() async throws {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let semaphore = Async.Semaphore(capacity: 0)
            let waiting = Task.immediate { try await semaphore.wait() }
            #expect(semaphore.metrics.waiters == 1)
            semaphore.signal()
            try await waiting.value
            #expect(semaphore.metrics.waiters == 0)
            #expect(semaphore.metrics.peak == 0)
            semaphore.signal()
            try await semaphore.wait()
            #expect(semaphore.metrics.acquisitions == 2)
        }

        @Test(.hang)
        func `The largest capacity takes a signal beyond its permits`() async throws {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let semaphore = Async.Semaphore(capacity: Cardinal.max)
            semaphore.signal()
            try await semaphore.wait()
            #expect(semaphore.metrics.outstanding == 0)
            #expect(semaphore.metrics.releases == 1)
        }

        @Test(.hang, arguments: [Duration.seconds(Int64.max), Duration(attoseconds: .max)])
        func `A wait takes a timeout longer than its clock can count`(timeout: Duration) async throws {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let semaphore = Async.Semaphore(capacity: 1)
            try await semaphore.wait()
            let waiting = Task.immediate { try await semaphore.wait(timeout: timeout) }
            #expect(semaphore.metrics.waiters == 1)
            semaphore.signal()
            try await waiting.value
            #expect(semaphore.metrics.timeouts == 0)
        }

        @Test(.hang)
        func `A timeout below zero ends the wait at once`() async throws {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let semaphore = Async.Semaphore(capacity: 0)
            await #expect(throws: Async.Semaphore.Error.timeout) {
                try await semaphore.wait(timeout: Duration(attoseconds: .min))
            }
        }

        @Test(.hang)
        func `A wait with a timeout takes a free permit, and none after shutdown`() async throws {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let semaphore = Async.Semaphore(capacity: 1)
            try await semaphore.wait(timeout: .seconds(3_600))
            #expect(semaphore.metrics.acquisitions == 1)
            semaphore.shutdown()
            await #expect(throws: Async.Semaphore.Error.shutdown) { try await semaphore.wait(timeout: .seconds(3_600)) }
        }

        @Test(.hang)
        func `A body that fails gives its permit back, and none runs after shutdown`() async {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let semaphore = Async.Semaphore(capacity: 1)
            await #expect(throws: Either<Async.Semaphore.Error, CancellationError>.self) {
                try await semaphore.permit { () async throws(CancellationError) in throw CancellationError() }
            }
            #expect(semaphore.metrics.outstanding == 0)
            #expect(semaphore.metrics.releases == 1)
            semaphore.shutdown()
            await #expect(throws: Either<Async.Semaphore.Error, CancellationError>.self) {
                try await semaphore.permit { () async throws(CancellationError) in Issue.record("the body ran") }
            }
            #expect(semaphore.metrics.releases == 1)
        }

        @Test(.hang)
        func `Holding a permit says whether there is one`() async {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let semaphore = Async.Semaphore(capacity: 1)
            #expect(await semaphore.hold())
            #expect(semaphore.metrics.outstanding == 1)
            semaphore.shutdown()
            #expect(await !semaphore.hold())
        }

        @Test(.hang)
        func `A wait that got its permit ends the sleep of its timeout`() async throws {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let semaphore = Async.Semaphore(capacity: 0)
            let (stream, end) = AsyncStream.makeStream(of: Never.self)
            let (told, ended) = AsyncStream.makeStream(of: Never.self)
            let clock = Told(end: stream, ended: ended)
            let waiting = Task.immediate { try await semaphore.wait(timeout: .seconds(1), clock: clock) }
            semaphore.signal()
            try await waiting.value
            for await _ in told {}
            end.finish()
            #expect(semaphore.metrics.timeouts == 0)
        }

        @Test(.hang)
        func `A wait times out once its clock has slept, and not before`() async throws {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let semaphore = Async.Semaphore(capacity: 0)
            let (stream, end) = AsyncStream.makeStream(of: Never.self)
            let (begun, began) = AsyncStream.makeStream(of: Never.self)
            let clock = Held(end: stream, began: began)
            let waiting = Task.immediate { try await semaphore.wait(timeout: .seconds(1), clock: clock) }
            for await _ in begun {}
            #expect(semaphore.metrics.waiters == 1)
            #expect(semaphore.metrics.timeouts == 0)
            end.finish()
            await #expect(throws: Async.Semaphore.Error.timeout) { try await waiting.value }
        }
    }
#endif
