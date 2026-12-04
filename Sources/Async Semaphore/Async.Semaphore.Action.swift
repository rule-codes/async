#if Semaphore
    #if !hasFeature(Embedded)
        extension Async.Semaphore {

            /// What a wait does after it has looked at the permits: take one, fail on shutdown, or suspend.
            enum Action {
                case acquired
                case shutdown
                case suspend
            }
        }
    #endif
#endif
