#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel where Element: ~Copyable {

            @usableFromInline
            enum End: Sendable {

                case finished

                case cut

                case failed(Failure)
            }
        }

    #endif
#endif
