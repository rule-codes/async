#if Bytes
    internal import Async
    import Async_Channel
    import Async_Semaphore
    import Byte
    import Cardinal
    import Index
    import Synchronization

    extension Async.Bytes.Channel.Gate {
        enum Terminal: Sendable {
            case finished
            case failed(Failure)
        }
    }

#endif
