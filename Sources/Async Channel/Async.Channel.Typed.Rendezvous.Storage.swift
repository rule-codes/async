#if Deque
    #if !hasFeature(Embedded)

        import Synchronization

        extension Async.Channel.Typed.Rendezvous where Element: ~Copyable {
            @usableFromInline
            final class Storage: Sendable {
                // swift-linter:disable:next lock without reason
                // REASON: senders and receivers meet here and a cancellation handler, which is synchronous, removes a waiter, so an actor cannot hold the channel; the waiting senders and receivers change together, which an atomic cannot do.
                @usableFromInline let mutex: Lock<State>

                @usableFromInline
                init() {
                    mutex = Lock(State())
                }

            }
        }

        extension Async.Channel.Typed.Rendezvous.Storage where Element: ~Copyable {
            @inlinable
            func withLock<T: ~Copyable>(_ body: (inout sending Async.Channel<Element>.Typed<Failure>.Rendezvous.State) -> sending T) -> sending T {
                mutex.withLock(body)
            }
        }

    #endif
#endif
