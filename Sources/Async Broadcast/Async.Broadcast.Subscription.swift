#if Dictionary
    #if !hasFeature(Embedded)

        extension Async.Broadcast {

            public struct Subscription: Sendable {
                let membership: Membership
            }
        }

        extension Async.Broadcast.Subscription: AsyncSequence {

            public func makeAsyncIterator() -> Iterator {
                Iterator(
                    membership: membership,
                    publication: Async.Publication<Async.Broadcast<Element, Failure>.Wait>()
                )
            }
        }

        extension Async.Broadcast.Subscription {

            public func cancel() { membership.broadcast.leave(membership.id) }
        }

    #endif
#endif
