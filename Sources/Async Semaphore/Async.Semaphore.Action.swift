#if Semaphore
    #if !hasFeature(Embedded)
        extension Async.Semaphore {

            enum Action {
                case acquired
                case shutdown
                case suspend
            }
        }
    #endif
#endif
