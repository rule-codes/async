#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel where Element: ~Copyable {

            @frozen
            public enum Sent: ~Copyable {

                case sent

                case refused(Element, Refusal)
            }
        }

        extension Async.Channel.Sent: Copyable where Element: Copyable {}

        extension Async.Channel.Sent: Sendable where Element: Sendable & ~Copyable {}

        extension Async.Channel.Sent: Swift.Equatable where Element: Swift.Equatable, Failure: Swift.Equatable {}
        extension Async.Channel.Sent: Swift.Hashable where Element: Swift.Hashable, Failure: Swift.Hashable {}
    #endif
#endif
