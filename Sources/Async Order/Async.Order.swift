#if !hasFeature(Embedded)
    public import Async
    internal import Synchronization

    extension Async {

        public final class Order: Sendable {

            // SAFETY: add is synchronous and callable from any code, so no actor can hold the order; the newest place, the count and the cancellations change together, which an atomic cannot do.
            let state = Mutex(State())

            public init() {}
        }
    }

    extension Async.Order {

        @discardableResult
        public func add<Success: Sendable>(
            name: Swift::String? = nil,
            priority: TaskPriority? = nil,
            _ work: @escaping @Sendable () async -> Success
        ) -> Task<Success, Never> {
            place { number, before in
                let task = Task(name: name, priority: priority) {
                    await before?()
                    defer { self.finish(number) }
                    return await work()
                }
                return (task, Self.ended(task))
            }
        }

        @discardableResult
        public func add<Success: Sendable>(
            name: Swift::String? = nil,
            priority: TaskPriority? = nil,
            _ work: @escaping @Sendable () async throws -> Success
        ) -> Task<Success, any Swift::Error> {
            place { number, before in
                let task = Task(name: name, priority: priority) {
                    await before?()
                    defer { self.finish(number) }
                    return try await work()
                }
                return (task, Self.ended(task))
            }
        }
    }

    extension Async.Order {

        public var isIdle: Swift::Bool {
            state.withLock { $0.cancellations.isEmpty }
        }

        public func cancel() {
            let cancellations = state.withLock { Array($0.cancellations.values) }
            for cancel in cancellations {
                cancel()
            }
        }
    }
#endif
