#if Clock
    public import Async
    public import Async_Semaphore

    extension Async.Stream.Unfold {

        @usableFromInline
        actor State<S: Sendable> {
            @usableFromInline
            var state: S

            @usableFromInline
            let nextFn: @Sendable (S) async -> (Element, S)?

            // swift-linter:disable:next lock without reason
            // REASON: a one-permit semaphore is a lock held across an await: it keeps one call at a time while that call awaits upstream, which neither Mutex nor an actor, which is reentrant, can do.
            @usableFromInline
            let turn = Async.Semaphore(capacity: 1)

            @usableFromInline
            init(initial: sending S, next: @escaping @Sendable (S) async -> (Element, S)?) {
                self.state = initial
                self.nextFn = next
            }
        }
    }

    extension Async.Stream.Unfold.State {
        @usableFromInline
        func next() async -> Element? {
            if Task.isCancelled { return nil }
            do throws(Async.Semaphore.Error) {
                try await turn.wait()
            } catch {
                return nil
            }
            defer { turn.signal() }
            guard let (element, newState) = await self.nextFn(state) else { return nil }
            // swift-linter:disable:next state split across await
            // REASON: `turn` lets one call of `next()` run at a time, so no other call changes `state` across the await.
            state = newState
            return element
        }
    }
#endif
