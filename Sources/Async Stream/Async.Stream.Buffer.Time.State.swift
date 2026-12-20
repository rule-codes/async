#if Clock
    public import Async
    internal import Async_Semaphore
    internal import Buffer
    internal import Buffer_Linear
    internal import Buffer_Ring
    public import Clock_Concurrency
    internal import Memory
    internal import Buffer_Sharing
    internal import Storage
    internal import Store

    extension Async.Stream.Buffer.Time {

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

    extension Async.Stream.Buffer.Time.State {
        @usableFromInline
        func next() async -> [Element]? {
            do throws(Async.Semaphore.Error) {
                return try await progress.access { progress in
                    if progress.upstreamDone {
                        return nil
                    }
                    let deadline = clock.now.advanced(by: duration)
                    while true {
                        if clock.now.duration(to: deadline) <= .zero {
                            let result = progress.drain()
                            if result.isEmpty && progress.upstreamDone {
                                return nil
                            }
                            return result
                        }

                        switch await pull.next(until: deadline, clock: clock) {
                        case .element(let element):
                            progress.queue.enqueue(element)

                        case .timerExpired:
                            return progress.drain()

                        case .upstreamComplete:
                            progress.upstreamDone = true
                            let result = progress.drain()
                            return result.isEmpty ? nil : result
                        }
                    }
                }
            } catch {
                return nil
            }
        }
    }
#endif
