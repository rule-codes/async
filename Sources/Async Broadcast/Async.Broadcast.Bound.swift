#if Dictionary
    #if !hasFeature(Embedded)

        extension Async.Broadcast {

            public enum Bound: Sendable, Hashable {

                case newest(Cardinal)

                case unbounded
            }
        }

        extension Async.Broadcast.Bound {

            var limit: UInt64? {
                switch self {
                case .unbounded: nil
                case .newest(let count): UInt64(clamping: UInt(count))
                }
            }
        }

    #endif
#endif
