#if Bytes
    internal import Async
    import Byte
    import Synchronization

    extension Async.Bytes.Channel.Accepted {
        final class Slot: Sendable {
            let chunk: Mutex<Async.Bytes.Chunk?>

            init(_ chunk: consuming Async.Bytes.Chunk) {
                self.chunk = Mutex(consume chunk)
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
