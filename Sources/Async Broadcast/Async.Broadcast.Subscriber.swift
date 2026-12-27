#if Dictionary
    #if !hasFeature(Embedded)

        extension Async.Broadcast {

            struct Subscriber {

                var cursor: UInt64

                let limit: UInt64?

                var wait: Wait?

                var later: [Wait] = []
            }
        }

        extension Async.Broadcast.Subscriber {

            func oldest(before end: UInt64) -> UInt64 {
                guard let limit, limit < end else { return 0 }
                return end - limit
            }

            mutating func add(_ wait: Async.Broadcast<Element, Failure>.Wait) {
                if self.wait == nil { self.wait = wait } else { later.append(wait) }
            }

            mutating func wake() -> Async.Broadcast<Element, Failure>.Wait? {
                defer { wait = later.isEmpty ? nil : later.removeFirst() }
                return wait
            }

            mutating func cancel(_ token: UInt64) -> Async.Broadcast<Element, Failure>.Wait? {
                guard wait?.token != token else { return wake() }
                let cancelled = later.first { $0.token == token }
                later.removeAll { $0.token == token }
                return cancelled
            }

            func end(_ outcome: Async.Broadcast<Element, Failure>.Next.Outcome) {
                wait?.end(outcome)
                for wait in later { wait.end(outcome) }
            }
        }

    #endif
#endif
