#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel.Typed where Element: ~Copyable {
            @usableFromInline
            enum Terminal: Sendable {
                case finished
                case failed(Failure)
            }
        }

    #endif
#endif
