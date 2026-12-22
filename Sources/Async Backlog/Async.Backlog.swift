#if Semaphore
    import Async_Semaphore
    public import Cardinal
    import _Concurrency

    extension Async {

        public actor Backlog {

            nonisolated let places: Async.Semaphore
            var running: [Swift::Int: Task<Void, Never>] = [:]
            var next = 0

            public init(bound: Cardinal) {
                self.places = Async.Semaphore(capacity: Swift::max(.one, bound))
            }
        }
    }

    extension Async.Backlog {

        public func add(_ work: @escaping @Sendable () async -> Void) {
            let number = next
            next += 1
            let places = self.places
            running[number] = Task {
                let held: Bool
                do throws(Async.Semaphore.Error) {
                    try await places.wait()
                    held = true
                } catch {
                    held = false
                }
                await work()
                if held { places.signal() }
                self.finished(number)
            }
        }

        public func drained() async {
            while let task = running.values.first {
                await task.value
            }
        }

        func finished(_ number: Swift::Int) {
            running[number] = nil
        }
    }
#endif
