#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel.Typed.Terminal where Element: ~Copyable {
            @usableFromInline
            final class Storage: Sendable {
                // swift-linter:disable:next lock without reason
                // REASON: the sender and the receiver each install their terminal from a synchronous call, so an actor cannot hold them; the two terminals of a channel are read and installed together, which an atomic cannot do.
                @usableFromInline let mutex: Lock<Async.Channel<Element>.Typed<Failure>.Terminals>

                @usableFromInline
                init() {
                    mutex = Lock(Async.Channel<Element>.Typed<Failure>.Terminals(sender: nil, receiver: nil))
                }

            }
        }

        extension Async.Channel.Typed.Terminal.Storage where Element: ~Copyable {
            @usableFromInline
            func install(_ terminal: Async.Channel<Element>.Typed<Failure>.Terminal, from direction: Async.Channel<Element>.Typed<Failure>.Direction) -> Bool {
                mutex.withLock { terminals in
                    switch direction {
                    case .sender:
                        guard terminals.sender == nil else { return false }
                        terminals.sender = terminal
                        return true

                    case .receiver:
                        guard terminals.receiver == nil else { return false }
                        terminals.receiver = terminal
                        return true
                    }
                }
            }

            @usableFromInline
            func terminal(from direction: Async.Channel<Element>.Typed<Failure>.Direction) -> Async.Channel<Element>.Typed<Failure>.Terminal? {
                mutex.withLock { terminals in
                    switch direction {
                    case .sender: terminals.sender
                    case .receiver: terminals.receiver
                    }
                }
            }
        }

    #endif
#endif
