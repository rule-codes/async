#if !hasFeature(Embedded)
    import Async
    import Async_Promise
    import Synchronization

    extension Async.Order {

        func place<Success: Sendable, Failure: Swift::Error>(
            _ make: (
                _ number: Swift::Int,
                _ before: (@Sendable () async -> Void)?
            ) -> (task: Task<Success, Failure>, passed: @Sendable () async -> Void)
        ) -> Task<Success, Failure> {
            state.withLock { state in
                state.count += 1
                let (task, passed) = make(state.count, state.newest)
                state.newest = passed
                state.cancellations[state.count] = { task.cancel() }
                return task
            }
        }

        func pass(_ number: Swift::Int) {
            let passed = state.withLock { state -> (@Sendable () async -> Void)? in
                guard number == state.count else { return nil }
                defer { state.newest = nil }
                return state.newest
            }
            _ = consume passed
        }

        func leave(_ number: Swift::Int) {
            let cancellation = state.withLock { $0.cancellations.removeValue(forKey: number) }
            _ = consume cancellation
        }

        func finish(_ number: Swift::Int) {
            pass(number)
            leave(number)
        }

        static func ended<Success: Sendable, Failure: Swift::Error>(
            _ task: Task<Success, Failure>
        ) -> @Sendable () async -> Void {
            { _ = await task.result }
        }

        static func started<Success: Sendable, Failure: Swift::Error>(
            _ task: Task<Success, Failure>,
            _ gate: Async.Gate
        ) -> @Sendable () async -> Void {
            {
                await withTaskPriorityEscalationHandler {
                    raise(task, to: Task.currentPriority)
                    await gate.wait()
                } onPriorityEscalated: { _, raised in
                    Task(priority: raised) { raise(task, to: raised) }
                }
            }
        }

        private static func raise<Success: Sendable, Failure: Swift::Error>(
            _ task: Task<Success, Failure>,
            to priority: TaskPriority
        ) {
            // TRACKING: rule-codes/toolchain-issues#196
            #if os(Windows)
                Task(priority: priority) { _ = await task.result }
            #else
                task.escalatePriority(to: priority)
            #endif
        }
    }
#endif
