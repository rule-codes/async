#if Deque
    #if !hasFeature(Embedded)

        public import Lock
        public import Synchronization

        extension Async.Channel.Line where Element: ~Copyable {

            @usableFromInline
            final class Asker: Sendable {

                @usableFromInline
                let isCancelled = Atomic(false)

                // SAFETY: the sender hands the element over inside the line's lock and the asker takes it after its wait, both in synchronous code, and it is any element, which an atomic cannot hold.
                @usableFromInline
                let element = Lock<Element?>(nil)

                @inlinable
                init() {}
            }
        }

        extension Async.Channel.Line.Asker where Element: ~Copyable {

            // SAFETY: the caller gives the element up: it was never shared, it goes to this one asker, and the caller does not touch it again.
            @unsafe
            @inlinable
            func hand(_ element: consuming Element) {
                var element: Element? = consume element
                unsafe self.element.unchecked { swap(&$0, &element) }
            }

            @inlinable
            func take() -> sending Element? { element.withLock { $0.take() } }
        }

    #endif
#endif
