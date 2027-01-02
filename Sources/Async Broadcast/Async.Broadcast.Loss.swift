#if Dictionary
    #if !hasFeature(Embedded)

        extension Async.Broadcast {
            public struct Loss: Sendable {

                public let subscriberID: UInt64

                public let droppedCount: Cardinal

                public let resumingAtIndex: UInt64

                public let reason: Reason

                @inlinable
                public init(
                    subscriberID: UInt64,
                    droppedCount: Cardinal,
                    resumingAtIndex: UInt64,
                    reason: Reason
                ) {
                    self.subscriberID = subscriberID
                    self.droppedCount = droppedCount
                    self.resumingAtIndex = resumingAtIndex
                    self.reason = reason
                }
            }
        }

        extension Async.Broadcast.Loss: Swift.Equatable where Element: Swift.Equatable, Failure: Swift.Equatable {}
        extension Async.Broadcast.Loss: Swift.Hashable where Element: Swift.Hashable, Failure: Swift.Hashable {}
    #endif
#endif
