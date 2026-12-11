#if Bytes
    public import Async
    public import Buffer_Linear
    public import Byte
    public import Index
    public import Memory
    public import Standard_Library_Extensions_Span

    extension Async.Bytes.Chunk {
        @frozen
        public struct Input: ~Copyable, Sendable {
            @usableFromInline
            var payload: Buffer<Storage::Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Byte>>.Linear

            @inlinable
            public init(capacity: Index<Byte>.Count) {
                self.payload = .init(minimumCapacity: capacity)
            }
        }
    }

    extension Async.Bytes.Chunk.Input {
        @inlinable
        public mutating func edit<Failure: Swift.Error, R: ~Copyable>(
            _ body: (inout Span<Byte>.Output) throws(Failure) -> R
        ) throws(Failure) -> R {
            try payload.edit(body)
        }

        @inlinable
        public consuming func finish() -> Async.Bytes.Chunk {
            .init(consume payload)
        }
    }
#endif
