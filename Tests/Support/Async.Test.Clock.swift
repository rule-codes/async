import Synchronization

extension Async.Test {
    package final class Clock: _Concurrency::Clock {
        package struct Instant: InstantProtocol {
            package var passed: Duration

            package init(passed: Duration = .zero) { self.passed = passed }

            package func advanced(by duration: Duration) -> Self { Self(passed: passed + duration) }
            package func duration(to other: Self) -> Duration { other.passed - passed }
            package static func < (left: Self, right: Self) -> Bool { left.passed < right.passed }
        }

        package let asks: AsyncStream<Duration>
        private let ask: AsyncStream<Duration>.Continuation
        private let holds: Duration
        // SAFETY: a clock answers its present time synchronously, so an actor cannot hold it.
        private let passed = Mutex(Duration.zero)

        package init(holds: Duration = .seconds(30)) {
            self.holds = holds
            (asks, ask) = AsyncStream.makeStream(of: Duration.self)
        }

        package var now: Instant { Instant(passed: passed.withLock { $0 }) }
        package var minimumResolution: Duration { .zero }

        package func sleep(until deadline: Instant, tolerance: Duration?) async throws {
            let step = now.duration(to: deadline)
            ask.yield(step)
            guard step < holds else {
                let (never, end) = AsyncStream.makeStream(of: Never.self)
                defer { end.finish() }
                for await _ in never {}
                try Task.checkCancellation()
                return
            }
            passed.withLock { $0 += step }
        }
    }
}
