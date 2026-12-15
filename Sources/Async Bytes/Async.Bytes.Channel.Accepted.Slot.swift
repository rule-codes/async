#if Bytes
    internal import Async
    import Byte
    import Lock

    extension Async.Bytes.Channel.Accepted {
        final class Slot: Sendable {
            // swift-linter:disable:next lock without reason
            // REASON: the writer leaves a chunk here and the reader takes it once through a synchronous take(), on any thread; a chunk is ~Copyable and does not fit an atomic.
            let chunk: Lock<Async.Bytes.Chunk?>

            init(_ chunk: consuming Async.Bytes.Chunk) {
                self.chunk = Lock(consume chunk)
            }

        }
    }

    extension Async.Bytes.Channel.Accepted.Slot {
        func take() -> sending Async.Bytes.Chunk {
            chunk.withLock { slot in
                guard let chunk = slot.take() else {
                    preconditionFailure("Accepted slot is taken exactly once")
                }
                return chunk
            }
        }
    }

#endif
