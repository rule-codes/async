#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel.Line where Element: ~Copyable {

            @usableFromInline
            enum Step: ~Copyable {

                case element(Element, Wakes)

                case end(Async.Channel<Element, Failure>.End)

                case wait
            }
        }

    #endif
#endif
