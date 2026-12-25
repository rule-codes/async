#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel.Line where Element: ~Copyable {

            @usableFromInline
            enum Waiting: ~Copyable {

                case admitted(Wakes)

                case refused(Async.Channel<Element, Failure>.Refusal)

                case waits
            }
        }

    #endif
#endif
