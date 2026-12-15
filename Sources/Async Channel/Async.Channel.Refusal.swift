#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel where Element: ~Copyable {

            public enum Refusal: Hashable, Sendable {

                case cancelled

                case closed

                case full
            }
        }

    #endif
#endif
