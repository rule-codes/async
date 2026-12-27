#if Dictionary
    #if !hasFeature(Embedded)

        extension Async.Broadcast {

            struct Wait {

                let token: UInt64

                let continuation: CheckedContinuation<Next.Outcome, Never>
            }
        }

        extension Async.Broadcast.Wait {

            func end(_ outcome: Async.Broadcast<Element, Failure>.Next.Outcome) { continuation.resume(returning: outcome) }
        }

    #endif
#endif
