#if Dictionary
    #if !hasFeature(Embedded)

        extension Async.Broadcast {

            struct Subscriber {

                var cursor: UInt64

                let limit: UInt64?

                var wait: Wait?
            }
        }

        extension Async.Broadcast.Subscriber {

            func oldest(before end: UInt64) -> UInt64 {
                guard let limit, limit < end else { return 0 }
                return end - limit
            }
        }

    #endif
#endif
