#if Deque
    import Memory_Allocator_Protocol
    #if !hasFeature(Embedded)

        import Queue
        internal import Deque
        internal import Memory
        internal import Memory_Allocator
        internal import Storage
        internal import Buffer
        internal import Buffer_Ring

        internal import Ownership
        public import Async_Waiter

        extension Async.Channel.Unbounded.State.Send where Element: ~Copyable {
            @usableFromInline
            enum Action: ~Copyable {
                case give(Async.Continuation<Async.Channel<Element>.Unbounded.State.Receive.Signal>.Unsafe, Element)
                case keep
                case shut
            }
        }

    #endif
#endif
