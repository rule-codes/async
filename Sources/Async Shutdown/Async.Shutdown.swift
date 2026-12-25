#if !hasFeature(Embedded)
    internal import Lock
    public import _Concurrency

    extension Async {

        public final class Shutdown: Sendable {

            // SAFETY: a request and a cancellation are synchronous and run on any thread, so an actor cannot hold the state; the request and its handlers change together, which an atomic cannot do.
            let state = Lock(State())

            public init() {}

            deinit {
                for (shutdown, number) in state.withLock({ $0.followed }) {
                    shutdown.withdraw(number)
                }
            }
        }
    }

    extension Async.Shutdown {

        @TaskLocal static var current: Async.Shutdown?

        public static var isRequested: Bool {
            current?.isRequested ?? false
        }

        nonisolated(nonsending)
            public static func wait() async throws(CancellationError)
        {
            try await (current ?? Async.Shutdown()).requested()
        }

        nonisolated(nonsending)
            public static func handling<Success, Failure: Swift.Error>(
                _ operation: nonisolated(nonsending) () async throws(Failure) -> Success,
                onRequest handler: @escaping @Sendable () -> Void
            ) async throws(Failure) -> Success
        {
            guard let current else { return try await operation() }
            let number = current.issue()
            // SAFETY: a request runs the handler synchronously on any thread; the end of the operation runs it where the request took it and has not come to it, or waits here until it is done.
            let hasRun = Lock(false)
            let once: @Sendable () -> Void = {
                hasRun.withLock { hasRun in
                    guard !hasRun else { return }
                    hasRun = true
                    handler()
                }
            }
            current.add(once, as: number)
            defer { if current.withdraw(number) == nil { once() } }
            return try await operation()
        }

        nonisolated(nonsending)
            public static func shielding<Success, Failure: Swift.Error>(
                _ operation: nonisolated(nonsending) () async throws(Failure) -> Success
            ) async throws(Failure) -> Success
        {
            guard current != nil else { return try await operation() }
            return try await scoped(to: nil, operation)
        }

        nonisolated(nonsending)
            private static func scoped<Success, Failure: Swift.Error>(
                to shutdown: Async.Shutdown?,
                _ operation: nonisolated(nonsending) () async throws(Failure) -> Success
            ) async throws(Failure) -> Success
        {
            try await $current.withValue(shutdown) { () async -> Result<Success, Failure> in
                do throws(Failure) {
                    return .success(try await operation())
                } catch {
                    return .failure(error)
                }
            }.get()
        }

        nonisolated(nonsending)
            public static func cancelling<Success: Sendable, Failure: Swift.Error>(
                _ operation: @escaping @Sendable () async throws(Failure) -> Success
            ) async throws(Failure) -> Success
        {
            let task = Task { () async -> Result<Success, Failure> in
                do throws(Failure) {
                    return .success(try await operation())
                } catch {
                    return .failure(error)
                }
            }
            return try await handling {
                await withTaskCancellationHandler {
                    await task.value
                } onCancel: {
                    task.cancel()
                }
            } onRequest: {
                task.cancel()
            }.get()
        }
    }

    extension Async.Shutdown {

        public var isRequested: Bool {
            state.withLock { $0.isRequested }
        }

        @discardableResult
        public func request() -> Bool {
            let handlers = state.withLock { state -> [Swift::Int: @Sendable () -> Void]? in
                guard !state.isRequested else { return nil }
                state.isRequested = true
                defer { state.handlers = [:] }
                return state.handlers
            }
            guard let handlers else { return false }
            for (_, handler) in handlers.sorted(by: { $0.key < $1.key }) {
                handler()
            }
            return true
        }

        nonisolated(nonsending)
            public func scope<Success, Failure: Swift.Error>(
                _ operation: nonisolated(nonsending) () async throws(Failure) -> Success
            ) async throws(Failure) -> Success
        {
            let inner = Async.Shutdown()
            inner.follow(self)
            if let outer = Self.current { inner.follow(outer) }
            return try await Self.scoped(to: inner, operation)
        }
    }

    extension Async.Shutdown {

        func issue() -> Swift::Int {
            state.withLock { state in
                state.issued += 1
                return state.issued
            }
        }

        func add(_ handler: @escaping @Sendable () -> Void, as number: Swift::Int) {
            let isRequested = state.withLock { state in
                if !state.isRequested { state.handlers[number] = handler }
                return state.isRequested
            }
            if isRequested { handler() }
        }

        @discardableResult
        func withdraw(_ number: Swift::Int) -> (@Sendable () -> Void)? {
            state.withLock { $0.handlers.removeValue(forKey: number) }
        }

        func follow(_ shutdown: Async.Shutdown) {
            let number = shutdown.issue()
            state.withLock { $0.followed.append((shutdown, number)) }
            shutdown.add({ [weak self] in self?.request() }, as: number)
        }

        nonisolated(nonsending)
            func requested() async throws(CancellationError)
        {
            let number = issue()
            await withTaskCancellationHandler {
                await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                    let isOver = state.withLock { state in
                        guard !state.isRequested, !Task.isCancelled else { return true }
                        state.handlers[number] = { continuation.resume() }
                        return false
                    }
                    if isOver { continuation.resume() }
                }
            } onCancel: {
                withdraw(number)?()
            }
            guard isRequested else { throw CancellationError() }
        }
    }
#endif
