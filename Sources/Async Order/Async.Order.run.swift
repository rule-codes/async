#if !hasFeature(Embedded)
    public import Async
    import Async_Promise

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
                    return await Self.run(work, on: actor, opening: gate)
                }
                return (task, Self.started(task, gate))
            }
        }

        @discardableResult
        public func add<Isolation: Actor, Success: Sendable>(
            name: Swift::String? = nil,
            priority: TaskPriority? = nil,
            on actor: Isolation,
            _ work: @escaping @Sendable (isolated Isolation) async throws -> Success
        ) -> Task<Success, any Swift::Error> {
            place { number, before in
                let gate = Async.Gate()
                let task = Task(name: name, priority: priority) {
                    await before?()
                    defer { self.leave(number) }
                    return try await Self.run(work, on: actor, opening: gate)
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
                let task = Task(name: name, priority: priority) {
                    await before?()
                    defer { self.leave(number) }
                    return await Self.run(work, opening: gate)
                }
                return (task, Self.started(task, gate))
            }
        }

        @discardableResult
        public func add<Success: Sendable>(
            name: Swift::String? = nil,
            priority: TaskPriority? = nil,
            on actor: MainActor,
            _ work: @escaping @MainActor () async throws -> Success
        ) -> Task<Success, any Swift::Error> {
            place { number, before in
                let gate = Async.Gate()
                let task = Task(name: name, priority: priority) {
                    await before?()
                    defer { self.leave(number) }
                    return try await Self.run(work, opening: gate)
                }
                return (task, Self.started(task, gate))
            }
        }

        static func run<Isolation: Actor, Success: Sendable, Failure: Swift::Error>(
            _ work: @Sendable (isolated Isolation) async throws(Failure) -> Success,
            on actor: isolated Isolation,
            opening gate: Async.Gate
        ) async throws(Failure) -> Success {
            gate.open()
            return try await work(actor)
        }

        @MainActor
        static func run<Success: Sendable, Failure: Swift::Error>(
            _ work: @MainActor () async throws(Failure) -> Success,
            opening gate: Async.Gate
        ) async throws(Failure) -> Success {
            gate.open()
            return try await work()
        }
    }
#endif
