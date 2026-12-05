#if Clock
    public import Async
    public import Clock_Concurrency

    extension Async.Stream.Repeat.Interval {

        @usableFromInline
        actor State {
            @usableFromInline
            let value: Element

            @usableFromInline
            let interval: Swift.Duration

            @usableFromInline
            var remaining: Int?

            @usableFromInline
            var first: Bool = true

            @usableFromInline
            let clock: Clock.`Any`<Swift.Duration>

            @usableFromInline
            init(value: sending Element, interval: Swift.Duration, count: Int?, clock: Clock.`Any`<Swift.Duration>) {
                self.clock = clock
                self.value = value
                self.interval = interval
                self.remaining = count
            }
        }
    }

    extension Async.Stream.Repeat.Interval.State {
        @usableFromInline
        func next() async -> Element? {
            if Task.isCancelled { return nil }
            if let r = remaining {
                if r <= 0 { return nil }
                remaining = r - 1
            }

            let wasFirst = first
            first = false
            if !wasFirst {
                do {
                    try await clock.sleep(for: interval)
                } catch {}
                if Task.isCancelled { return nil }
            }

            return value
        }
    }
#endif
