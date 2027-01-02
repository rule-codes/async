#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel where Element: ~Copyable {

            @frozen
            public enum Pushed: ~Copyable {

                case ready

                case full

                case closed(Element)
            }
        }

        extension Async.Channel.Pushed: Copyable where Element: Copyable {}

        extension Async.Channel.Pushed: Sendable where Element: Sendable & ~Copyable {}

        extension Async.Channel.Pushed: Swift.Equatable where Element: Swift.Equatable, Failure: Swift.Equatable {}
        extension Async.Channel.Pushed: Swift.Hashable where Element: Swift.Hashable, Failure: Swift.Hashable {}
    #endif
#endif
