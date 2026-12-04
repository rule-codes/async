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
            struct State: ~Copyable {
                var buffer: Deque<Buffer<Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Element>>.Ring> = .init()
                var continuation: CheckedContinuation<Void, Never>?
                var isFinished: Bool = false
                #if DEBUG
                    var hasWaitingConsumer: Bool = false
                #endif
            }
        }

    #endif
#endif
