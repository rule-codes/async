import Async_Promise

#if !hasFeature(Embedded)
    extension Async {

        public enum Deadline {}
    }

    extension Async.Deadline {

        public static func value<Value: Sendable>(
            within limit: Duration,
            otherwise fallback: Value,
            of work: @escaping @Sendable () async -> Value
        ) async -> Value {
            await value(within: limit, on: ContinuousClock(), otherwise: fallback, of: work)
        }

        public static func value<Value: Sendable, Timer: Clock & Sendable>(
            within limit: Timer.Duration,
            on clock: Timer,
            otherwise fallback: Value,
            of work: @escaping @Sendable () async -> Value
        ) async -> Value where Timer.Duration: Sendable {
            let promise = Async.Promise<Value>()
            let working = Task {
                promise.fulfill(await work())
            }
            let timing = Task {
                do {
                    try await clock.sleep(for: limit)
                } catch {
                    return
                }
                promise.fulfill(fallback)
            }
            let value = await withTaskCancellationHandler {
                await promise.value()
            } onCancel: {
                promise.fulfill(fallback)
            }
            working.cancel()
            timing.cancel()
            return value
        }
    }
#endif
