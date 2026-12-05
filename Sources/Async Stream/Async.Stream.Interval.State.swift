#if Clock
    public import Async
    public import Clock_Concurrency

    extension Async.Stream.Interval where Element == Int {

        @usableFromInline
        actor State {
            @usableFromInline
            let duration: Swift.Duration

            @usableFromInline
            var count: Int = 0

            @usableFromInline
            var started: Bool = false

            @usableFromInline
            let clock: Clock.`Any`<Swift.Duration>

            @usableFromInline
            init(duration: Swift.Duration, clock: Clock.`Any`<Swift.Duration>) {
                self.clock = clock
                self.duration = duration
            }
        }
    }

    extension Async.Stream.Interval.State {
        @usableFromInline
        func next() async -> Int? {
            if Task.isCancelled { return nil }

            let wasStarted = started
            started = true
            if wasStarted {
                do {
                    try await clock.sleep(for: duration)
                } catch {}
                if Task.isCancelled { return nil }
            }

            defer { count += 1 }
            return count
        }
    }
#endif
