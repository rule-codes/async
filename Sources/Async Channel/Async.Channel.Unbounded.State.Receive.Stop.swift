#if Deque
    import Memory
    #if !hasFeature(Embedded)

        import Queue
        internal import Deque
        internal import Storage
        internal import Buffer
        internal import Buffer_Ring

        internal import Ownership
        public import Async_Waiter

        extension Async.Channel.Unbounded.State.Receive where Element: ~Copyable {
            @usableFromInline
            enum Stop: ~Copyable, Sendable {
                case none
                case stop(Async.Continuation<Async.Channel<Element>.Unbounded.State.Receive.Signal>.Unsafe)
            }
        }

    #endif
#endif
