#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel where Element: ~Copyable {

            public struct Marks: Hashable, Sendable {

                public let low: Cardinal

                public let high: Cardinal

                @inlinable
                public init(low: Cardinal, high: Cardinal) {
                    precondition(low <= high)
                    self.low = low
                    self.high = high
                }
            }
        }

    #endif
#endif
