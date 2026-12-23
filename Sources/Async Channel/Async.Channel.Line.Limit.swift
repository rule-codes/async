#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel.Line where Element: ~Copyable {

            enum Limit: Sendable {

                case none

                case count(Cardinal)

                case marks(Async.Channel<Element, Failure>.Marks)
            }
        }

    #endif
#endif
