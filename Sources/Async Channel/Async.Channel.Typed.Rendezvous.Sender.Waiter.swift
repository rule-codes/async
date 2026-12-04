#if Deque
    #if !hasFeature(Embedded)

        import Memory_Allocator_Protocol
        public import Async_Waiter
        public import Ownership
        import Deque
        import Memory
        import Memory_Allocator
        import Storage
        import Buffer
        import Buffer_Ring

        extension Async.Channel.Typed.Rendezvous.Sender where Element: ~Copyable {
            @usableFromInline
            final class Waiter: Sendable {
                @usableFromInline let element: Ownership.Slot<Element>
                @usableFromInline let continuation: Ownership.Slot<Continuation>
                @usableFromInline let flag: Async.Waiter.Flag

                @usableFromInline
                init(_ element: consuming sending Element) {
                    self.element = Ownership.Slot(consume element)
                    self.continuation = Ownership.Slot()
                    self.flag = Async.Waiter.Flag()
                }
            }
        }

        extension Async.Channel.Typed.Rendezvous.Sender.Waiter where Element: ~Copyable {
            @usableFromInline typealias Continuation = Async.Continuation<Async.Channel<Element>.Typed<Failure>.Rendezvous.Sender.Signal>.Unsafe
        }

    #endif
#endif
