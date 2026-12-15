#if Deque
    #if !hasFeature(Embedded)

        import Synchronization
        public import Ownership
        import Buffer
        import Buffer_Linear
        import Buffer_Ring
        import Memory
        import Buffer_Sharing
        import Storage
        import Store

        extension Async.Channel.Unbounded where Element: ~Copyable {

            @usableFromInline
            final class Storage: Sendable {
                // swift-linter:disable:next lock without reason
                // REASON: send is synchronous and a cancellation handler, which is synchronous, removes a waiting receiver, so an actor cannot hold the channel; the buffer and the waiting receivers change together, which an atomic cannot do.
                @usableFromInline
                let mutex: Lock<State>

                @usableFromInline
                let deliverySlot: Ownership.Slot<Element>

                @usableFromInline
                init() {
                    self.mutex = Lock(State())
                    self.deliverySlot = Ownership.Slot()
                }

                deinit {
                    let action = withLock { state in
                        state.close()
                    }

                    switch consume action {
                    case .none:
                        break

                    case .end(let cont):
                        cont.resume(returning: .closed)
                    }
                }
            }
        }

        extension Async.Channel.Unbounded.Storage where Element: ~Copyable {
            @inlinable
            func withLock<T: ~Copyable, E: Swift::Error>(
                _ body: (inout sending Async.Channel<Element>.Unbounded.State) throws(E) -> sending T
            ) throws(E) -> sending T {
                try mutex.withLock(body)
            }

            @usableFromInline
            static func handleReceive(
                _ action: consuming sending Async.Channel<Element>.Unbounded.State.Receive.Step,
                storage: Async.Channel<Element>.Unbounded.Storage
            ) {

                switch consume action {
                case .val(let element, let receiver):
                    _ = storage.deliverySlot.store(element)
                    if let receiver { receiver.resume(returning: .delivered) }

                case .end(let receiver):
                    if let receiver { receiver.resume(returning: .closed) }

                case .wait:
                    break

                case .cancelled(let receiver):
                    if let receiver { receiver.resume(returning: .cancelled) }
                }
            }
        }

    #endif
#endif
