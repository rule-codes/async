#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel where Element: ~Copyable {

            enum End {

                case finished

                case cut

                case failed(Failure)
            }
        }

    #endif
#endif
