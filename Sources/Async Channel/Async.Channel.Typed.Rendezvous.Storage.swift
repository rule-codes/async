#if Deque
    #if !hasFeature(Embedded)

        import Synchronization

        extension Async.Channel.Typed.Rendezvous where Element: ~Copyable {
            @usableFromInline
            final class Storage: Sendable {
                @usableFromInline let mutex: Async.Mutex<State>

                @usableFromInline
                init() {
                    mutex = Async.Mutex(State())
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
