#if Clock
    public import Async
    internal import Async_Semaphore
    internal import Ownership

    extension Async.Stream.Concat {

        @usableFromInline
        final class State: Sendable {
            let progress: Async.Semaphore.Exclusive<Progress>

            @usableFromInline
            init(a: Async.Stream<Element>, b: Async.Stream<Element>) {
                self.progress = .init(
                    Progress(boxA: .init(a.makeAsyncIterator()), boxB: .init(b.makeAsyncIterator()))
                )
            }
        }
    }

    extension Async.Stream.Concat.State {
        @usableFromInline
        func next() async -> Element? {
            do throws(Async.Semaphore.Error) {
                return try await progress.access { progress in
                    if progress.inFirst {
                        if let element = await progress.boxA.next() {
                            return element
                        }
                        progress.inFirst = false
                    }
                    return await progress.boxB.next()
                }
            } catch {
                return nil
            }
        }
    }
#endif
