#if (os(macOS) || os(Linux)) && !DEBUG
    import Async
    import Benchmark
    import Testing

    extension Allocations {

        // CEILING: A wait runs two child tasks in a task group: one sleeps and one waits for the ring.
        @Test(.timeLimit(.minutes(1)))
        func `Async.Bell.wait(_:least:clock:) runs its two child tasks`() async {
            let bell = Async.Bell()
            await Self.record("Async.Bell.wait(_:least:clock:)", expected: 24) {
                bell.ring()
                await bell.wait(.seconds(60), least: .zero, clock: ContinuousClock())
            }
        }
    }
#endif
