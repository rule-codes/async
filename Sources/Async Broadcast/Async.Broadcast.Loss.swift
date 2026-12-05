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

        extension Async.Broadcast.Loss {
            @_disfavoredOverload
            @available(
                *,
                deprecated,
                message: "rewrite: Loss.init(subscriberID: $0, droppedCount: Cardinal(UInt(clamping: $1)), resumingAtIndex: $2, reason: $3)"
            )
            @inlinable
            public init(subscriberID: UInt64, droppedCount: some BinaryInteger, resumingAtIndex: UInt64, reason: Reason) {
                self.init(
                    subscriberID: subscriberID,
                    droppedCount: Cardinal(UInt(clamping: droppedCount)),
                    resumingAtIndex: resumingAtIndex,
                    reason: reason
                )
            }
        }

    #endif
#endif
