#if Dictionary
    #if !hasFeature(Embedded)

        extension Async.Broadcast {

            enum End {

                case finished

                case failed(Failure)
            }
        }

        extension Async.Broadcast.End {

            var outcome: Async.Broadcast<Element, Failure>.Next.Outcome {
                switch self {
                case .finished: .finished
                case .failed(let failure): .failed(failure)
                }
            }
        }

    #endif
#endif
