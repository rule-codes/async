#if Deque
    #if !hasFeature(Embedded)

        public import Async_Waiter
        public import Buffer
        public import Buffer_Ring
        public import Deque
        public import Memory
        public import Queue
        public import Storage

        extension Async.Channel.Line where Element: ~Copyable {

            @usableFromInline
            struct Left: ~Copyable {

                @usableFromInline
                var kept: Deque<Buffer<Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Element>>.Ring>

                @usableFromInline
                var waiting: Async.Waiter.Queue.Unbounded<Async.Channel<Element, Failure>.Refusal?, Parcel>

                @usableFromInline
                var watches: [Async.Channel<Element, Failure>.Watch]

                @inlinable
                init(
                    kept: consuming Deque<Buffer<Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Element>>.Ring>,
                    waiting: consuming Async.Waiter.Queue.Unbounded<Async.Channel<Element, Failure>.Refusal?, Parcel>,
                    watches: [Async.Channel<Element, Failure>.Watch]
                ) {
                    self.kept = kept
                    self.waiting = waiting
                    self.watches = watches
                }
            }
        }

    #endif
#endif
