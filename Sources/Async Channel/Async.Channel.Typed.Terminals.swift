#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel.Typed where Element: ~Copyable {
            @usableFromInline
            struct Terminals: Sendable {
                @usableFromInline var sender: Terminal?
                @usableFromInline var receiver: Terminal?
            }
        }

    #endif
#endif
