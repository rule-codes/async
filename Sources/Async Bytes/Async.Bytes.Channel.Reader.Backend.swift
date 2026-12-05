#if Bytes
    public import Async
    public import Async_Channel
    internal import Byte
    import Cardinal
    internal import Index

    extension Async.Bytes.Channel.Reader {
        enum Backend: ~Copyable, Sendable {
            case bounded(Async.Channel<Async.Bytes.Channel<Failure>.Accepted>.Typed<Failure>.Receiver, Async.Bytes.Channel<Failure>.Gate)
            case rendezvous(Async.Channel<Async.Bytes.Chunk>.Typed<Failure>.Rendezvous.Receiver)
        }
    }

#endif
