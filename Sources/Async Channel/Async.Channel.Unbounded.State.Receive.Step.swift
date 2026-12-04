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

        extension Async.Channel.Unbounded.State.Receive where Element: ~Copyable {
            @usableFromInline
            enum Step: ~Copyable {
                case val(
                    Element,
                    receiver: Async.Continuation<Async.Channel<Element>.Unbounded.State.Receive.Signal>.Unsafe?
                )
                case end(receiver: Async.Continuation<Async.Channel<Element>.Unbounded.State.Receive.Signal>.Unsafe?)
                case wait
                case cancelled(receiver: Async.Continuation<Async.Channel<Element>.Unbounded.State.Receive.Signal>.Unsafe?)
            }
        }

    #endif
#endif
