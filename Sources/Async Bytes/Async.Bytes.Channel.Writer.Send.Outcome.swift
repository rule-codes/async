#if Bytes
    public import Async_Primitive
    public import Async_Channel
    import Byte
    import Synchronization

    extension Async.Bytes.Channel.Writer.Send {
        /// The ownership-preserving result of any byte-channel send.
        public enum Outcome: ~Copyable {
            case sent
            case rejected(Async.Bytes.Chunk, Async.Bytes.Channel<Failure>.Error)
        }
    }
#endif
