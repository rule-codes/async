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
                case .unbounded: return nil

                case .newest(let count):
                    precondition(count > .zero)
                    return UInt64(Int(clamping: count))
                }
            }
        }

    #endif
#endif
