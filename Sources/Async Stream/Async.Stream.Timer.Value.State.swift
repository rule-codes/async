#if Clock
    public import Async
    public import Clock_Concurrency

    extension Async.Stream.Timer.Value {

        @usableFromInline
        actor State {
            @usableFromInline
            let delay: Swift.Duration

            @usableFromInline
            let value: Element

            @usableFromInline
            var fired: Bool = false

            @usableFromInline
            let clock: Clock.`Any`<Swift.Duration>

            @usableFromInline
            init(delay: Swift.Duration, value: sending Element, clock: Clock.`Any`<Swift.Duration>) {
                self.clock = clock
                self.delay = delay
                self.value = value
            }
        }
    }

    extension Async.Stream.Timer.Value.State {
        @usableFromInline
        func next() async -> Element? {
            if fired { return nil }
            if Task.isCancelled { return nil }

            do {
                try await clock.sleep(for: delay)
            } catch {}
            if Task.isCancelled || fired { return nil }

            fired = true
            return value
        }
    }
#endif
