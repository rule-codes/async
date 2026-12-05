#if Bytes
    public import Async
    internal import Async_Channel
    internal import Byte
    internal import Index
    internal import Pair

    extension Async {
        /// Owned byte chunks and the channel that passes them between tasks.
        public enum Bytes {}
    }

#endif
