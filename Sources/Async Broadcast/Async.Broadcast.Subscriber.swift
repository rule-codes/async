#if Dictionary
    #if !hasFeature(Embedded)

        extension Async.Broadcast {

            struct Subscriber {

                var cursor: UInt64

                let limit: UInt64?

                var wait: Wait = .init()

                var continuation: CheckedContinuation<Next.Outcome, Never>?
            }
        }

        extension Async.Broadcast.Subscriber {

            func oldest(before end: UInt64) -> UInt64 {
                guard let limit else { return 0 }
                return end - Swift::min(end, limit)
            }
        }

    #endif
#endif
