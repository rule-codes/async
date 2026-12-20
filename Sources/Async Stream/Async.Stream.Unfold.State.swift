#if Clock
    public import Async
    internal import Async_Semaphore

    extension Async.Stream.Unfold {

        @usableFromInline
        final class State<S: Sendable>: Sendable {
            let state: Async.Semaphore.Exclusive<S>

            @usableFromInline
            let nextFn: @Sendable (S) async -> (Element, S)?

            @usableFromInline
            init(initial: sending S, next: @escaping @Sendable (S) async -> (Element, S)?) {
                self.state = .init(initial)
                self.nextFn = next
            }
        }
    }

    extension Async.Stream.Unfold.State {
        @usableFromInline
        func next() async -> Element? {
            if Task.isCancelled { return nil }
            do throws(Async.Semaphore.Error) {
                return try await state.access { state in
                    guard let (element, newState) = await nextFn(state) else { return nil }
                    state = newState
                    return element
                }
            } catch {
                return nil
            }
        }
    }
#endif
