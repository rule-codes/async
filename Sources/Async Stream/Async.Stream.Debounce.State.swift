#if Clock
    public import Async
    public import Clock_Concurrency

    extension Async.Stream.Debounce {

        @usableFromInline
        actor State {
            @usableFromInline
            let pull: Async.Stream<Element>.Pull

            @usableFromInline
            let duration: Swift.Duration

            @usableFromInline
            var pending: Element?

            @usableFromInline
            var upstreamDone: Bool = false

            @usableFromInline
            let clock: Clock.`Any`<Swift.Duration>

            @usableFromInline
            init(stream: Async.Stream<Element>, duration: Swift.Duration, clock: Clock.`Any`<Swift.Duration>) {
                self.clock = clock
                self.pull = Async.Stream<Element>.Pull(
                    box: Async.Stream<Element>.Iterator.Box(stream.makeAsyncIterator())
                )
                self.duration = duration
            }
        }
    }

    extension Async.Stream.Debounce.State {
        @usableFromInline
        func next() async -> Element? {
            let resolvedClock = clock
            if upstreamDone {

                if let element = pending {
                    pending = nil
                    return element
                }
                return nil
            }

            while true {

                let deadline = pending == nil ? nil : resolvedClock.now.advanced(by: duration)
                let result = await pull.next(until: deadline, clock: resolvedClock)

                switch result {
                case .element(let element):
                    // swift-linter:disable:next state split across await
                    // REASON: the newest element replaces whatever is pending, which is what a debounce does; the value read before the await set only the deadline.
                    pending = element
                    continue

                case .timerExpired:

                    if let element = pending {
                        pending = nil
                        return element
                    }
                    continue

                case .upstreamComplete:
                    // swift-linter:disable:next state split across await
                    // REASON: `upstreamDone` only goes from false to true, and upstream completion sets it whatever another call did meanwhile.
                    upstreamDone = true

                    if let element = pending {
                        pending = nil
                        return element
                    }
                    return nil
                }
            }
        }
    }
#endif
