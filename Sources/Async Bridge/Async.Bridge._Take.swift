#if Bridge
    #if !hasFeature(Embedded)

        import Queue
        import Deque
        import Synchronization
        import Memory
        import Memory_Allocator
        import Storage
        import Buffer
        import Buffer_Ring

        extension Async.Bridge where Element: ~Copyable {
            enum _Take: ~Copyable {
                case element(Element)
                case finished
                case suspend
            }
        }

    #endif
#endif
