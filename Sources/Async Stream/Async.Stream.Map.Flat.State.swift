#if Clock
    public import Async
    public import Async_Semaphore
    public import Ownership

    extension Async.Stream.Map.Flat {
        @usableFromInline
        actor State<U: Sendable> {
            @usableFromInline
            let outerBox: Async.Stream<Element>.Iterator.Box<Async.Stream<Element>.Iterator>

            @usableFromInline
            let transform: Transform

            @usableFromInline
            var innerBox: Async.Stream<Element>.Iterator.Box<Async.Stream<U>.Iterator>?

            // swift-linter:disable:next lock without reason
            // REASON: a one-permit semaphore is a lock held across an await: it keeps one call at a time while that call awaits upstream, which neither Mutex nor an actor, which is reentrant, can do.
            @usableFromInline
            let turn = Async.Semaphore(capacity: 1)

            @usableFromInline
            init(stream: Async.Stream<Element>, transform: Transform) {
                self.outerBox = Async.Stream<Element>.Iterator.Box(stream.makeAsyncIterator())
                self.transform = transform
            }
        }
    }

    extension Async.Stream.Map.Flat.State {
    }

    extension Async.Stream.Map.Flat.State {
        @usableFromInline
        func next() async -> U? {
            do throws(Async.Semaphore.Error) {
                try await turn.wait()
            } catch {
                return nil
            }
            defer { turn.signal() }
            while true {
                if let inner = innerBox, let element = await inner.next() {
                    return element
                }

                guard let outerElement = await outerBox.next() else {
                    return nil
                }

                let innerStream: Async.Stream<U>
                switch transform {
                case .sync(let f): innerStream = f(outerElement)
                case .async(let f): innerStream = await f(outerElement)
                }
                // swift-linter:disable:next state split across await
                // REASON: `turn` lets one call of `next()` run at a time, so no other call changes `innerBox` across the await.
                innerBox = Async.Stream<Element>.Iterator.Box(innerStream.makeAsyncIterator())
            }
        }
    }
#endif
