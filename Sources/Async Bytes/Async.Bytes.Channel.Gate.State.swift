#if Bytes
    public import Async
    import Async_Channel
    import Async_Semaphore
    import Byte
    import Cardinal
    import Index
    import Synchronization

    extension Async.Bytes.Channel.Gate {
        struct State: Sendable {
            var terminal: Terminal?
        }
    }

#endif
