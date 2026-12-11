#if Bytes
    public import Async
    public import Buffer_Linear
    public import Byte
    public import Index
    public import Memory
    public import Standard_Library_Extensions_Span

    extension Async.Bytes {
        @frozen
        public struct Chunk: ~Copyable, Sendable {
            @usableFromInline
            var payload: Buffer<Storage::Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Byte>>.Linear

            @inlinable
            public init<Failure: Swift.Error>(
                capacity: Index<Byte>.Count,
                initializingWith initialize: (inout Span<Byte>.Output) throws(Failure) -> Void
            ) throws(Failure) {
                self.init(try .init(capacity: capacity, initializingWith: initialize))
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
        @inlinable
        public var count: Index<Byte>.Count { payload.count }

        @inlinable
        public var span: Swift.Span<Byte> {
            @_lifetime(borrow self)
            borrowing get {
                payload.span
            }
        }

        @inlinable
        public consuming func split(maximum: Index<Byte>.Count) -> Split {
            let parts = payload.split(maximum: maximum)
            return .init(prefix: .init(consume parts.prefix), remainder: .init(consume parts.remainder))
        }
    }

#endif
