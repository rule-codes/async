#if Clock
    public import Async
    public import Async_Semaphore
    public import Ownership

    extension Async.Stream.Drop {

        @usableFromInline
        actor While {
            @usableFromInline
            let box: Async.Stream<Element>.Iterator.Box<Async.Stream<Element>.Iterator>

            // swift-linter:disable:next lock without reason
            // REASON: a one-permit semaphore is a lock held across an await: it keeps one call at a time while that call awaits upstream, which neither Mutex nor an actor, which is reentrant, can do.
            @usableFromInline
            let turn = Async.Semaphore(capacity: 1)

            @usableFromInline
            let predicate: @Sendable (Element) -> Bool

            @usableFromInline
            var dropping: Bool = true

            @usableFromInline
            init(stream: Async.Stream<Element>, predicate: @escaping @Sendable (Element) -> Bool) {
                self.box = Async.Stream<Element>.Iterator.Box(stream.makeAsyncIterator())
                self.predicate = predicate
            }
        }
    }

    extension Async.Stream.Drop.While {
        @usableFromInline
        func next() async -> Element? {
            do throws(Async.Semaphore.Error) {
                try await turn.wait()
            } catch {
                return nil
            }
            defer { turn.signal() }
            while dropping {
                guard let element = await box.next() else { return nil }
                if !predicate(element) {
                    // swift-linter:disable:next state split across await
                    // REASON: `turn` lets one call of `next()` run at a time, so no other call changes `dropping` across the await.
                    dropping = false
                    return element
                }
            }
            return await box.next()
        }
    }
#endif
