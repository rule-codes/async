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

    #endif
#endif
