#if Waiter
    #if !hasFeature(Embedded)
        import Async
        import Async_Lifecycle
        internal import Async_Waiter
        import Synchronization

        extension Async.Barrier {

            enum SuspendAction: Sendable {
                case resumeImmediately(Outcome)
                case release(
                    others: [WaiterEntry],
                    callbacks: [@Sendable () -> Void],
                    mineOutcome: Outcome
                )
                case suspended(id: UInt64)
            }
        }
    #endif
#endif
