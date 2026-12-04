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

        extension Async.Channel.Bounded.State where Element: ~Copyable {
            @usableFromInline
            struct Close: ~Copyable, Sendable {

                @usableFromInline
                var receiverToResume: Async.Continuation<Async.Channel<Element>.Bounded.State.Receive.Signal>.Unsafe?
                @usableFromInline
                var sendersToCancel: Deque<Buffer<Storage::Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Async.Continuation<Async.Channel<Element>.Error?>.Unsafe>>.Ring>

                @usableFromInline
                init(
                    receiverToResume: consuming Async.Continuation<Async.Channel<Element>.Bounded.State.Receive.Signal>.Unsafe?,
                    sendersToCancel: consuming Deque<Buffer<Storage::Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Async.Continuation<Async.Channel<Element>.Error?>.Unsafe>>.Ring>
                ) {
                    self.receiverToResume = receiverToResume
                    self.sendersToCancel = sendersToCancel
                }
            }
        }

    #endif
#endif
