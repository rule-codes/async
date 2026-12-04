#if Deque
    internal import Memory_Allocator_Protocol

    #if !hasFeature(Embedded)

        public import Async_Waiter
        internal import Ownership
        internal import Queue
        public import Deque
        public import Memory
        public import Memory_Allocator
        public import Storage
        public import Buffer
        public import Buffer_Ring

        extension Async.Channel.Bounded.State.Receive where Element: ~Copyable {
            @usableFromInline
            enum Action: ~Copyable {

                case returnElement(
                    Element,
                    resumeSender: Async.Continuation<Async.Channel<Element>.Error?>.Unsafe?,
                    cancelled: Deque<
                        Buffer<Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Async.Continuation<Async.Channel<Element>.Error?>.Unsafe>>.Ring
                    >?,
                    receiver: Async.Continuation<Async.Channel<Element>.Bounded.State.Receive.Signal>.Unsafe?
                )

                case suspend

                case returnNil(receiver: Async.Continuation<Async.Channel<Element>.Bounded.State.Receive.Signal>.Unsafe?)

                case rejectCancelled(
                    receiver: Async.Continuation<Async.Channel<Element>.Bounded.State.Receive.Signal>.Unsafe?
                )
            }
        }

    #endif
#endif
