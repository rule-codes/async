#if Clock
    public import Async
    internal import Async_Semaphore
    internal import Ownership

    extension Async.Stream.Last {

        @usableFromInline
        final class State: Sendable {
            let progress: Async.Semaphore.Exclusive<Progress>

            @usableFromInline
            init(stream: Async.Stream<Element>) {
                self.progress = .init(Progress(box: .init(stream.makeAsyncIterator())))
            }
        }
    }

    extension Async.Stream.Last.State {
        @usableFromInline
        func next() async -> Element? {
            do throws(Async.Semaphore.Error) {
                return try await progress.access { progress in
                    if progress.done { return nil }
                    while let element = await progress.box.next() {
                        progress.lastElement = element
                    }
                    progress.done = true
                    return progress.lastElement
                }
            } catch {
                return nil
            }
        }
    }
#endif
