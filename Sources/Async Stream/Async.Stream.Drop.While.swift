#if Clock
    public import Async
    internal import Async_Semaphore
    internal import Ownership

    extension Async.Stream.Drop {

        @usableFromInline
        final class While: Sendable {
            let progress: Async.Semaphore.Exclusive<Progress>

            @usableFromInline
            let predicate: @Sendable (Element) -> Bool

            @usableFromInline
            init(stream: Async.Stream<Element>, predicate: @escaping @Sendable (Element) -> Bool) {
                self.progress = .init(Progress(box: .init(stream.makeAsyncIterator())))
                self.predicate = predicate
            }
        }
    }

    extension Async.Stream.Drop.While {
        @usableFromInline
        func next() async -> Element? {
            do throws(Async.Semaphore.Error) {
                return try await progress.access { progress in
                    while progress.dropping {
                        guard let element = await progress.box.next() else { return nil }
                        if !predicate(element) {
                            progress.dropping = false
                            return element
                        }
                    }
                    return await progress.box.next()
                }
            } catch {
                return nil
            }
        }
    }
#endif
