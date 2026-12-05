#if Dictionary
    #if !hasFeature(Embedded)

        extension Async.Broadcast.Loss {
            public enum Reason: Sendable, Equatable {

                case capacityLimit
            }
        }

    #endif
#endif
