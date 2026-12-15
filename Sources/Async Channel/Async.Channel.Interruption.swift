#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel where Element: ~Copyable {

            public enum Interruption: Swift::Error {

                case cancelled

                case cut

                case failed(Failure)
            }
        }

        extension Async.Channel.Interruption: Equatable where Element: ~Copyable, Failure: Equatable {}

        extension Async.Channel.Interruption: Hashable where Element: ~Copyable, Failure: Hashable {}

    #endif
#endif
