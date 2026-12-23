#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel.Line where Element: ~Copyable {

            enum Delivery: Sendable {

                case element

                case cancelled

                case end(Async.Channel<Element, Failure>.End)
            }
        }

    #endif
#endif
