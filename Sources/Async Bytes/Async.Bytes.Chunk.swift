#if Bytes
    public import Async_Primitive
    public import Buffer_Linear
    public import Byte
    public import Index
    public import Memory_Allocator_Protocol
    public import Standard_Library_Extensions_Span

    extension Async.Bytes {
        /// An owned, contiguous, initialized sequence of bytes.
        ///
        /// A chunk is move-only. Its backing allocation is private and is exposed
        /// only through a lifetime-bound span borrow.
        @frozen
        public struct Chunk: ~Copyable, Sendable {
            @usableFromInline
            var payload: Buffer<Storage::Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Byte>>.Linear

            /// Creates a chunk by initializing its payload through an output span.
            @inlinable
            public init<Failure: Swift.Error>(
                capacity: Index<Byte>.Count,
                initializingWith initialize: (inout Span<Byte>.Output) throws(Failure) -> Void
            ) throws(Failure) {
                self.payload = try .init(capacity: capacity, initializingWith: initialize)
            }

            @usableFromInline
            init(
                _ payload:
                    consuming Buffer<Storage::Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Byte>>.Linear
            ) {
                self.payload = consume payload
            }
        }
    }

    extension Async.Bytes.Chunk {
        /// The initialized byte count, rather than the allocation capacity.
        @inlinable
        public var count: Index<Byte>.Count { payload.count }

        /// A lifetime-bound view of the initialized bytes.
        ///
        /// The view cannot outlive this chunk and never exposes its backing
        /// storage. Its extent is the payload's initialized prefix.
        @inlinable
        public var span: Swift.Span<Byte> {
            @_lifetime(borrow self)
            borrowing get {
                payload.span
            }
        }

        /// Consumes this chunk into an owned prefix and owned remainder.
        ///
        /// This forwards to `Buffer.Linear.split(maximum:)`; it relocates bytes
        /// into distinct allocations and deliberately makes no zero-copy claim.
        @inlinable
        public consuming func split(maximum: Index<Byte>.Count) -> Split {
            let parts = payload.split(maximum: maximum)
            return .init(prefix: .init(consume parts.prefix), remainder: .init(consume parts.remainder))
        }
    }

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
