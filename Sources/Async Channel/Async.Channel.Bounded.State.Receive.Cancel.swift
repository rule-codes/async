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

        extension Async.Channel.Bounded.State.Receive where Element: ~Copyable {
            @usableFromInline
            enum Cancel: ~Copyable, Sendable {
                case resumeWithCancellation(Async.Continuation<Async.Channel<Element>.Bounded.State.Receive.Signal>.Unsafe)
                case none
            }
        }

    #endif
#endif
