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

        extension Async.Channel.Bounded.State.Send where Element: ~Copyable {
            @usableFromInline
            enum Decision: ~Copyable {

                case deliverToReceiver(
                    Async.Continuation<Async.Channel<Element>.Bounded.State.Receive.Signal>.Unsafe,
                    Element
                )

                case buffered

                case suspend(flag: Async.Waiter.Flag)

                case rejectClosed
            }
        }

    #endif
#endif
