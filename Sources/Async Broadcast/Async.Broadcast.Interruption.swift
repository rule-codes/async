#if Dictionary
    #if !hasFeature(Embedded)

        extension Async.Broadcast {

            public enum Interruption: Swift::Error {

                case cancelled

                case failed(Failure)
            }
        }

        extension Async.Broadcast.Interruption: Equatable where Failure: Equatable {}

        extension Async.Broadcast.Interruption: Hashable where Failure: Hashable {}

    #endif
#endif
