#if Bytes
    public import Async
    public import Async_Channel
    import Byte
    import Synchronization

    extension Async.Bytes.Channel.Writer {
        enum Backend: Sendable {
            case bounded(Async.Channel<Async.Bytes.Channel<Failure>.Accepted>.Typed<Failure>.Sender, Async.Bytes.Channel<Failure>.Gate)
            case rendezvous(Async.Channel<Async.Bytes.Chunk>.Typed<Failure>.Rendezvous.Sender)
        }
    }

#endif
