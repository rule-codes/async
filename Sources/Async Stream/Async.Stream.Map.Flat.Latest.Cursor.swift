#if Clock
    extension Async.Stream.Map.Flat.Latest {

        @usableFromInline
        final class Cursor<U: Sendable>: Sendable {
            @usableFromInline
            let state: Async.Stream<Element>.Map.Flat.Latest.State<U>

            @usableFromInline
            let outerTask: Task<Void, Never>

            @usableFromInline
            init(
                base: Async.Stream<Element>,
                transform: Async.Stream<Element>.Map.Flat.Latest.State<U>.Transform
            ) {
                let state = Async.Stream<Element>.Map.Flat.Latest.State<U>()
                self.state = state
                self.outerTask = Task {
                    for await element in base {
                        let inner: Async.Stream<U>
                        switch transform {
                        case .sync(let f): inner = f(element)
                        case .async(let f): inner = await f(element)
                        }
                        state.switchInner(to: inner)
                    }
                    state.finishOuter()
                }
            }

            deinit {
                outerTask.cancel()
                state.cancel()
            }
        }
    }

    extension Async.Stream.Map.Flat.Latest.Cursor {
        @usableFromInline
        func next() async -> U? {
            let result = await state.next()
            if result == nil {
                outerTask.cancel()
                state.cancel()
            }
            return result
        }
    }
#endif
