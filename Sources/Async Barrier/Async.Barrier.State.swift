#if !hasFeature(Embedded)
    import Async_Primitive
    import Async_Lifecycle
    internal import Async_Waiter
    import Synchronization

    extension Async.Barrier {

        struct State: Sendable {

            var arrived: Int = 0

            var cancelled: Int = 0

            var asyncWaiters: [UInt64: WaiterEntry] = [:]

            var callbackWaiters: [@Sendable () -> Void] = []

            var nextID: UInt64 = 0

            var released: Bool = false
        }
    }
#endif
