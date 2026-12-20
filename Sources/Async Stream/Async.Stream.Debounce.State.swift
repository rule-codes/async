#if Clock
    public import Async
    internal import Async_Semaphore
    public import Clock_Concurrency

    extension Async.Stream.Debounce {

        @usableFromInline
        final class State: Sendable {
            @usableFromInline
            let pull: Async.Stream<Element>.Pull

            @usableFromInline
            let duration: Swift.Duration

            @usableFromInline
            let clock: Clock.`Any`<Swift.Duration>

            let progress: Async.Semaphore.Exclusive<Progress>

            @usableFromInline
            init(stream: Async.Stream<Element>, duration: Swift.Duration, clock: Clock.`Any`<Swift.Duration>) {
                self.clock = clock
                self.pull = Async.Stream<Element>.Pull(
                    box: Async.Stream<Element>.Iterator.Box(stream.makeAsyncIterator())
                )
                self.duration = duration
                self.progress = .init(Progress())
            }
        }
    }

    extension Async.Stream.Debounce.State {
        @usableFromInline
        func next() async -> Element? {
            do throws(Async.Semaphore.Error) {
                return try await progress.access { progress in
                    if progress.upstreamDone {
                        return progress.takePending()
                    }
                    while true {
                        let deadline = progress.pending == nil ? nil : clock.now.advanced(by: duration)
                        switch await pull.next(until: deadline, clock: clock) {
                        case .element(let element):
                            progress.pending = element

                        case .timerExpired:
                            if let element = progress.takePending() {
                                return element
                            }

                        case .upstreamComplete:
                            progress.upstreamDone = true
                            return progress.takePending()
                        }
                    }
                }
            } catch {
                return nil
            }
        }
    }
#endif
