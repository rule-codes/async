#if Bytes
    public import Async
    import Async_Semaphore
    import Byte

    extension Async.Bytes.Channel {
        struct Reservation: ~Copyable, Sendable {
            let semaphore: Async.Semaphore
            var remaining: Int

            init(semaphore: Async.Semaphore, count: Int) {
                self.semaphore = semaphore
                self.remaining = count
            }

            deinit {
                for _ in 0..<remaining { semaphore.signal() }
            }
        }
    }

    extension Async.Bytes.Channel.Reservation {
        mutating func release(_ count: Int) {
            precondition(count <= remaining)
            for _ in 0..<count { semaphore.signal() }
            remaining -= count
        }
    }

#endif
