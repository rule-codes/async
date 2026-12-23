#if Deque
    #if !hasFeature(Embedded)

        import Async_Waiter
        import Buffer
        import Buffer_Ring
        import Deque
        import Memory
        import Queue
        import Storage

        extension Async.Channel.Line where Element: ~Copyable {

            struct Left: ~Copyable {

                var kept: Deque<Buffer<Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Element>>.Ring>

                var waiting: Async.Waiter.Queue.Unbounded<Async.Channel<Element, Failure>.Refusal?, Parcel>

                var watches: [Async.Channel<Element, Failure>.Watch]
            }
        }

    #endif
#endif
