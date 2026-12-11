#if Bytes
    public import Async
    public import Async_Channel
    import Byte
    import Synchronization

    extension Async.Bytes.Channel.Writer.Send {
        public enum Outcome: ~Copyable {
            case sent
            case rejected(Async.Bytes.Chunk, Async.Bytes.Channel<Failure>.Error)
        }
    }
#endif
