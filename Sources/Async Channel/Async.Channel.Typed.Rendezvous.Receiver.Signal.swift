#if Deque
    #if !hasFeature(Embedded)

        import Memory_Allocator_Protocol
        public import Async_Waiter
        internal import Ownership
        import Deque
        import Memory
        import Memory_Allocator
        import Storage
        import Buffer
        import Buffer_Ring

        extension Async.Channel.Typed.Rendezvous.Receiver where Element: ~Copyable {
            @usableFromInline
            enum Signal: Sendable {
                case delivered
                case terminal(Async.Channel<Element>.Typed<Failure>.Terminal)
                case cancelled
            }
        }

    #endif
#endif
