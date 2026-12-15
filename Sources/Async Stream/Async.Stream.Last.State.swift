#if Clock
    public import Async
    public import Async_Semaphore
    public import Ownership

    extension Async.Stream.Last {

        @usableFromInline
        actor State {
            @usableFromInline
            let box: Async.Stream<Element>.Iterator.Box<Async.Stream<Element>.Iterator>

            // swift-linter:disable:next lock without reason
            // REASON: a one-permit semaphore is a lock held across an await: it keeps one call at a time while that call awaits upstream, which neither Mutex nor an actor, which is reentrant, can do.
            @usableFromInline
            let turn = Async.Semaphore(capacity: 1)

            @usableFromInline
            var lastElement: Element?

            @usableFromInline
            var done: Bool = false

            @usableFromInline
            init(stream: Async.Stream<Element>) {
                self.box = Async.Stream<Element>.Iterator.Box(stream.makeAsyncIterator())
            }
        }
    }

    extension Async.Stream.Last.State {
        @usableFromInline
        func next() async -> Element? {
            do throws(Async.Semaphore.Error) {
                try await turn.wait()
            } catch {
                return nil
            }
            defer { turn.signal() }
            if done { return nil }

            while let element = await box.next() {
                lastElement = element
            }

            // swift-linter:disable:next state split across await
            // REASON: `turn` lets one call of `next()` run at a time, so no other call changes `done` across the await.
            done = true
            return lastElement
        }
    }
#endif
