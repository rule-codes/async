#if Clock
    public import Async
    internal import Async_Semaphore
    internal import Ownership

    extension Async.Stream.Map.Flat {

        @usableFromInline
        final class State<U: Sendable>: Sendable {
            @usableFromInline
            let transform: Transform

            let progress: Async.Semaphore.Exclusive<Progress>

            @usableFromInline
            init(stream: Async.Stream<Element>, transform: Transform) {
                self.progress = .init(Progress(outerBox: .init(stream.makeAsyncIterator())))
                self.transform = transform
            }
        }
    }

    extension Async.Stream.Map.Flat.State {
        @usableFromInline
        func next() async -> U? {
            do throws(Async.Semaphore.Error) {
                return try await progress.access { progress in
                    while true {
                        if let inner = progress.innerBox, let element = await inner.next() {
                            return element
                        }
                        guard let outerElement = await progress.outerBox.next() else {
                            return nil
                        }
                        let innerStream: Async.Stream<U>
                        switch transform {
                        case .sync(let f): innerStream = f(outerElement)
                        case .async(let f): innerStream = await f(outerElement)
                        }
                        progress.innerBox = Async.Stream<Element>.Iterator.Box(innerStream.makeAsyncIterator())
                    }
                }
            } catch {
                return nil
            }
        }
    }
#endif
