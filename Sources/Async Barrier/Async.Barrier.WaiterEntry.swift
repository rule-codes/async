#if Waiter
    #if !hasFeature(Embedded)
        import Async
        import Async_Lifecycle
        internal import Async_Waiter
        import Synchronization

        extension Async.Barrier {

            struct WaiterEntry: Sendable {
                let continuation: CheckedContinuation<Outcome, Never>
                let flag: Async.Waiter.Flag
            }
        }
    #endif
#endif
