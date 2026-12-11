#if Bytes
    public import Async
    import Async_Channel
    import Byte
    import Synchronization

    extension Async.Bytes.Channel.Writer {
        public enum Send {}
    }
#endif
