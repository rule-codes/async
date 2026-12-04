#if Bytes
    public import Async
    internal import Async_Channel
    internal import Byte
    import Cardinal
    internal import Index

    extension Async.Bytes.Channel.Reader {
        struct Pending: ~Copyable, Sendable {
            var chunk: Async.Bytes.Chunk
            var reservation: Async.Bytes.Channel<Failure>.Reservation
        }
    }

#endif
