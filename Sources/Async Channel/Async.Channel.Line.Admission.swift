#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel.Line where Element: ~Copyable {

            enum Admission: ~Copyable {

                case admitted(Wakes)

                case refused(Async.Channel<Element, Failure>.Refusal)
            }
        }

    #endif
#endif
