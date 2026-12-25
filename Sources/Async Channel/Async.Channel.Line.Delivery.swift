#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel.Line where Element: ~Copyable {

            @usableFromInline
            enum Delivery: Sendable {

                case element

                case cancelled

                case end(Async.Channel<Element, Failure>.End)
            }
        }

    #endif
#endif
