#if !hasFeature(Embedded)
    public import Async
    import Async_Promise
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
        public func add<Success: Sendable, Failure: Swift::Error>(
            name: Swift::String? = nil,
            priority: TaskPriority? = nil,
            _ work: @escaping @Sendable () async throws(Failure) -> Success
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

    extension Async.Order {

        @discardableResult
        public func add<Isolation: Actor, Success: Sendable>(
            name: Swift::String? = nil,
            priority: TaskPriority? = nil,
            on actor: Isolation,
            _ work: @escaping @Sendable (isolated Isolation) async -> Success
        ) -> Task<Success, Never> {
            place { number, before in
                let gate = Async.Gate()
                let task = Task(name: name, priority: priority) {
                    await before?()
                    defer { self.leave(number) }
                    return await self.run(work, on: actor, opening: gate, passing: number)
                }
                return (task, Self.started(task, gate))
            }
        }

        @discardableResult
        public func add<Isolation: Actor, Success: Sendable, Failure: Swift::Error>(
            name: Swift::String? = nil,
            priority: TaskPriority? = nil,
            on actor: Isolation,
            _ work: @escaping @Sendable (isolated Isolation) async throws(Failure) -> Success
        ) -> Task<Success, any Swift::Error> {
            place { number, before in
                let gate = Async.Gate()
                let task = Task(name: name, priority: priority) {
                    await before?()
                    defer { self.leave(number) }
                    return try await self.run(work, on: actor, opening: gate, passing: number)
                }
                return (task, Self.started(task, gate))
            }
        }

        @discardableResult
        public func add<Success: Sendable>(
            name: Swift::String? = nil,
            priority: TaskPriority? = nil,
            on actor: MainActor,
            _ work: @escaping @MainActor () async -> Success
        ) -> Task<Success, Never> {
            place { number, before in
                let gate = Async.Gate()
                guard let before else {
                    let task = Task(name: name, priority: priority) { @MainActor in await self.run(work, opening: gate, passing: number) }
                    return (task, Self.started(task, gate))
                }
                let task = Task(name: name, priority: priority) {
                    await before()
                    return await self.run(work, opening: gate, passing: number)
                }
                return (task, Self.started(task, gate))
            }
        }

        @discardableResult
        public func add<Success: Sendable, Failure: Swift::Error>(
            name: Swift::String? = nil,
            priority: TaskPriority? = nil,
            on actor: MainActor,
            _ work: @escaping @MainActor () async throws(Failure) -> Success
        ) -> Task<Success, any Swift::Error> {
            place { number, before in
                let gate = Async.Gate()
                guard let before else {
                    let task = Task(name: name, priority: priority) { @MainActor in try await self.run(work, opening: gate, passing: number) }
                    return (task, Self.started(task, gate))
                }
                let task = Task(name: name, priority: priority) {
                    await before()
                    return try await self.run(work, opening: gate, passing: number)
                }
                return (task, Self.started(task, gate))
            }
        }

        @discardableResult
        public func add<Success: Sendable>(
            name: Swift::String? = nil,
            priority: TaskPriority? = nil,
            holding actor: MainActor,
            _ work: @escaping @MainActor () async -> Success
        ) -> Task<Success, Never> {
            place { number, before in
                guard let before else {
                    let task = Task(name: name, priority: priority) { @MainActor in await self.run(work, finishing: number) }
                    return (task, Self.ended(task))
                }
                let task = Task(name: name, priority: priority) {
                    await before()
                    return await self.run(work, finishing: number)
                }
                return (task, Self.ended(task))
            }
        }

        @discardableResult
        public func add<Success: Sendable, Failure: Swift::Error>(
            name: Swift::String? = nil,
            priority: TaskPriority? = nil,
            holding actor: MainActor,
            _ work: @escaping @MainActor () async throws(Failure) -> Success
        ) -> Task<Success, any Swift::Error> {
            place { number, before in
                guard let before else {
                    let task = Task(name: name, priority: priority) { @MainActor in try await self.run(work, finishing: number) }
                    return (task, Self.ended(task))
                }
                let task = Task(name: name, priority: priority) {
                    await before()
                    return try await self.run(work, finishing: number)
                }
                return (task, Self.ended(task))
            }
        }

        func run<Isolation: Actor, Success: Sendable, Failure: Swift::Error>(
            _ work: @Sendable (isolated Isolation) async throws(Failure) -> Success,
            on actor: isolated Isolation,
            opening gate: Async.Gate,
            passing number: Swift::Int
        ) async throws(Failure) -> Success {
            gate.open()
            pass(number)
            return try await work(actor)
        }

        @MainActor
        func run<Success: Sendable, Failure: Swift::Error>(
            _ work: @MainActor () async throws(Failure) -> Success,
            opening gate: Async.Gate,
            passing number: Swift::Int
        ) async throws(Failure) -> Success {
            gate.open()
            pass(number)
            defer { leave(number) }
            return try await work()
        }

        @MainActor
        func run<Success: Sendable, Failure: Swift::Error>(
            _ work: @MainActor () async throws(Failure) -> Success,
            finishing number: Swift::Int
        ) async throws(Failure) -> Success {
            defer { finish(number) }
            return try await work()
        }
    }
#endif
