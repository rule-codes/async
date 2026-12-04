#if Bytes
    public import Async
    import Byte
    import Synchronization

    extension Async.Bytes.Channel {
        /// A positively admitted chunk and its still-owned byte charge.
        struct Accepted: ~Copyable, Sendable {

            let chunk: Slot
            var reservation: Reservation

            init(chunk: Slot, reservation: consuming Reservation) {
                self.chunk = chunk
                self.reservation = consume reservation
            }
        }
    }

#endif
