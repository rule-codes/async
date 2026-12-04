#if Waiter
    #if !hasFeature(Embedded)
        import Async
        import Async_Lifecycle
        internal import Async_Waiter
        import Synchronization

        extension Async.Barrier {

            enum ResolveAction: Sendable {

                case releaseAndRun(callbacks: [@Sendable () -> Void])

                case runImmediate

                case suspended
            }
        }

        extension Async.Barrier.ResolveAction {
            func execute(immediateCallback: @Sendable () -> Void) {
                switch self {
                case .releaseAndRun(let callbacks):
                    for cb in callbacks { cb() }
                    immediateCallback()

                case .runImmediate:
                    immediateCallback()

                case .suspended:
                    break
                }
            }
        }
    #endif
#endif
