#if Bytes
    public import Async
    internal import Buffer_Linear
    internal import Byte
    internal import Index
    internal import Memory_Allocator_Protocol
    internal import Standard_Library_Extensions_Span

    extension Async.Bytes.Chunk {
        /// The two independently owned pieces of a split chunk.
        @frozen
        public struct Split: ~Copyable, Sendable {
            public let prefix: Async.Bytes.Chunk
            public let remainder: Async.Bytes.Chunk

            @inlinable
            init(prefix: consuming Async.Bytes.Chunk, remainder: consuming Async.Bytes.Chunk) {
                self.prefix = consume prefix
                self.remainder = consume remainder
            }
        }
    }

#endif
