#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel.Typed where Element: ~Copyable {
            @usableFromInline
            enum Direction: Sendable {
                case sender
                case receiver
            }
        }

    #endif
#endif
