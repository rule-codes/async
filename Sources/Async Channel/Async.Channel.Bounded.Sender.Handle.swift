#if Deque
    internal import Memory_Allocator_Protocol

    #if !hasFeature(Embedded)

        public import Async_Waiter
        internal import Ownership
        internal import Queue
        internal import Deque
        internal import Memory
        internal import Memory_Allocator
        internal import Storage
        internal import Buffer
        internal import Buffer_Ring

        extension Async.Channel.Bounded.Sender where Element: ~Copyable {
            @usableFromInline
            final class Handle: Sendable {
                @usableFromInline
                let storage: Async.Channel<Element>.Bounded.Storage

                @usableFromInline
                init(storage: Async.Channel<Element>.Bounded.Storage) {
                    self.storage = storage
                }

                deinit {

                    var closeAction = storage.withLock { state in
                        state.close()
                    }

                    if let receiver = closeAction.receiverToResume.take() {
                        receiver.resume(returning: .closed)
                    }

                    while let continuation = closeAction.sendersToCancel.take(from: .front) {
                        continuation.resume(returning: .closed)
                    }
                }
            }
        }

    #endif
#endif
