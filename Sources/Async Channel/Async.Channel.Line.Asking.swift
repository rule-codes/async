#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel.Line where Element: ~Copyable {

            enum Asking: ~Copyable {

                case done(Delivery, Wakes)

                case waits(Wakes)
            }
        }

    #endif
#endif
