#if Bytes
    public import Async_Primitive
    import Byte
    import Synchronization

    extension Async.Bytes.Channel {
        /// A positively admitted chunk and its still-owned byte charge.
        struct Accepted: ~Copyable, Sendable {
            final class Slot: Sendable {
                let chunk: Mutex<Async.Bytes.Chunk?>

                init(_ chunk: consuming Async.Bytes.Chunk) {
                    self.chunk = Mutex(consume chunk)
                }

                func take() -> sending Async.Bytes.Chunk {
                    chunk.withLock { slot in
                        guard let chunk = slot.take() else {
                            preconditionFailure("Accepted slot is taken exactly once")
                        }
                        return chunk
                    }
                }
            }

            let chunk: Slot
            var reservation: Reservation

            init(chunk: Slot, reservation: consuming Reservation) {
                self.chunk = chunk
                self.reservation = consume reservation
            }
        }
    }
#endif
