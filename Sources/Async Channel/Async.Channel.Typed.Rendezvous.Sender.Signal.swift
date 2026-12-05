#if Deque
    #if !hasFeature(Embedded)

        import Memory
        public import Async_Waiter
        internal import Ownership
        import Deque
        import Storage
        import Buffer
        import Buffer_Ring

        extension Async.Channel.Typed.Rendezvous.Sender where Element: ~Copyable {
            @usableFromInline
            enum Signal: Sendable {
                case sent
                case rejected(Async.Channel<Element>.Typed<Failure>.Error)
            }
        }

    #endif
#endif
