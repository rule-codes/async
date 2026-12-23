#if Deque
    #if !hasFeature(Embedded)

        import Ownership

        extension Async.Channel.Line where Element: ~Copyable {

            struct Parcel: Sendable {

                let slot: Ownership.Slot<Element>

                let size: UInt
            }
        }

    #endif
#endif
