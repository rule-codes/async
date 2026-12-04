#if Bytes
    public import Async
    import Async_Channel
    import Byte
    import Synchronization

    extension Async.Bytes.Channel.Writer {
        /// Namespace for ownership-preserving send results.
        public enum Send {}
    }
#endif
