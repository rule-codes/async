#if Dictionary
    #if !hasFeature(Embedded)

        extension Async.Broadcast {

            final class Membership: Sendable {
                let broadcast: Async.Broadcast<Element, Failure>
                let id: UInt64

                init(broadcast: Async.Broadcast<Element, Failure>, id: UInt64) {
                    self.broadcast = broadcast
                    self.id = id
                }

                deinit { broadcast.leave(id) }
            }
        }

    #endif
#endif
