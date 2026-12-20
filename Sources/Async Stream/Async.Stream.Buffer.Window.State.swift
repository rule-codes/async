#if Clock
    public import Async
    internal import Async_Semaphore
    internal import Buffer
    import Buffer_Linear
    internal import Buffer_Ring
    public import Clock_Concurrency
    internal import Memory
    import Buffer_Sharing
    import Storage
    import Store

    extension Async.Stream.Buffer.Window {

        @usableFromInline
        final class State: Sendable {
            @usableFromInline
            let pull: Async.Stream<Element>.Pull

            @usableFromInline
            let count: Int

            @usableFromInline
            let duration: Swift.Duration

            @usableFromInline
            let clock: Clock.`Any`<Swift.Duration>

            let progress: Async.Semaphore.Exclusive<Progress>

            @usableFromInline
            init(
                stream: Async.Stream<Element>,
                count: Int,
                duration: Swift.Duration,
                clock: Clock.`Any`<Swift.Duration>
            ) {
                self.clock = clock
                self.pull = Async.Stream<Element>.Pull(
                    box: Async.Stream<Element>.Iterator.Box(stream.makeAsyncIterator())
                )
                self.count = max(1, count)
                self.duration = duration
                self.progress = .init(Progress())
            }
        }
    }

    extension Async.Stream.Buffer.Window.State {
        @usableFromInline
        func next() async -> [Element]? {
            do throws(Async.Semaphore.Error) {
                return try await progress.access { progress in
                    if progress.upstreamDone && progress.queue.isEmpty {
                        return nil
                    }
                    var deadline = clock.now.advanced(by: duration)
                    while true {
                        if progress.elementCount >= count {
                            return progress.take(count)
                        }
                        if progress.upstreamDone {
                            let result = progress.drain()
                            return result.isEmpty ? nil : result
                        }
                        let now = clock.now
                        if now.duration(to: deadline) <= .zero {
                            let result = progress.drain()
                            if result.isEmpty {
                                deadline = now.advanced(by: duration)
                                continue
                            }
                            return result
                        }

                        switch await pull.next(until: deadline, clock: clock) {
                        case .element(let element):
                            progress.queue.enqueue(element)
                            progress.elementCount += 1

                        case .timerExpired:
                            if !progress.queue.isEmpty {
                                return progress.drain()
                            }

                        case .upstreamComplete:
                            progress.upstreamDone = true
                        }
                    }
                }
            } catch {
                return nil
            }
        }
    }
#endif
