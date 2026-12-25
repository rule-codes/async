#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel.Line where Element: ~Copyable {

            @usableFromInline
            enum Wake: Sendable {

                case cancelled

                case look
            }
        }

    #endif
#endif
