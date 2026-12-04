#if Deque
    internal import Memory_Allocator_Protocol

    #if !hasFeature(Embedded)

        public import Async_Waiter
        public import Ownership
        internal import Queue
        internal import Deque
        internal import Memory
        internal import Memory_Allocator
        internal import Storage
        internal import Buffer
        internal import Buffer_Ring

        extension Async.Channel.Bounded.State where Element: ~Copyable {
            @usableFromInline
            struct Sender: ~Copyable, Sendable {
                @usableFromInline
                let slot: Ownership.Slot<Element>
                @usableFromInline
                let continuation: Async.Continuation<Async.Channel<Element>.Error?>.Unsafe
                @usableFromInline
                let flag: Async.Waiter.Flag

                @usableFromInline
                init(
                    slot: Ownership.Slot<Element>,
                    continuation: consuming Async.Continuation<Async.Channel<Element>.Error?>.Unsafe,
                    flag: Async.Waiter.Flag
                ) {
                    self.slot = slot
                    self.continuation = continuation
                    self.flag = flag
                }
            }
        }

    #endif
#endif
