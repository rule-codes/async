#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel.Line where Element: ~Copyable {

            @usableFromInline
            enum Admission: ~Copyable, Sendable {

                case admitted(Wakes)

                case refused(Async.Channel<Element, Failure>.Refusal)
            }
        }

    #endif
#endif
