#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel where Element: ~Copyable {

            public enum Room: Hashable, Sendable {

                case free

                case closed
            }
        }

    #endif
#endif
