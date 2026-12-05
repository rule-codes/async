#if Waiter

    extension Async.Waiter.Queue.Flagged where Metadata: ~Copyable {
        @frozen
        public struct Split: ~Copyable, Sendable {

            public let reason: Async.Waiter.Flag.Reason

            public var entry: Async.Waiter.Entry<Outcome, Metadata>

            @inlinable
            public init(
                reason: Async.Waiter.Flag.Reason,
                entry: consuming Async.Waiter.Entry<Outcome, Metadata>
            ) {
                self.reason = reason
                self.entry = entry
            }
        }
    }

#endif
