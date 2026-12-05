#if Deque
    import Memory
    #if !hasFeature(Embedded)

        import Queue
        internal import Deque
        internal import Storage
        internal import Buffer
        internal import Buffer_Ring

        internal import Ownership
        public import Async_Waiter

        extension Async.Channel.Unbounded.State where Element: ~Copyable {
            @usableFromInline
            enum Receive {}
        }

    #endif
#endif
