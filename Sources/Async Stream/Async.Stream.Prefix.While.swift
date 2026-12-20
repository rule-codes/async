#if Clock
    public import Async
    internal import Async_Semaphore
    internal import Ownership

    extension Async.Stream.Prefix {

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

    extension Async.Stream.Prefix.While {
        @usableFromInline
        func next() async -> Element? {
            do throws(Async.Semaphore.Error) {
                return try await progress.access { progress in
                    if progress.done { return nil }
                    guard let element = await progress.box.next() else { return nil }
                    guard predicate(element) else {
                        progress.done = true
                        return nil
                    }
                    return element
                }
            } catch {
                return nil
            }
        }
    }
#endif
