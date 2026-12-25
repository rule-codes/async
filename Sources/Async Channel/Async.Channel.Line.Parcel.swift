#if Deque
    #if !hasFeature(Embedded)

        public import Ownership

        extension Async.Channel.Line where Element: ~Copyable {

            @usableFromInline
            struct Parcel: Sendable {

                @usableFromInline
                let slot: Ownership.Slot<Element>

                @usableFromInline
                let size: UInt

                @inlinable
                init(slot: Ownership.Slot<Element>, size: UInt) {
                    self.slot = slot
                    self.size = size
                }
            }
        }

    #endif
#endif
