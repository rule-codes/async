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

        extension Async.Channel.Bounded.State where Element: ~Copyable {
            @usableFromInline
            struct Receiver: ~Copyable, Sendable {
                @usableFromInline
                let continuation: Async.Continuation<Async.Channel<Element>.Bounded.State.Receive.Signal>.Unsafe

                @usableFromInline
                init(continuation: consuming Async.Continuation<Async.Channel<Element>.Bounded.State.Receive.Signal>.Unsafe) {
                    self.continuation = continuation
                }
            }
        }

    #endif
#endif
