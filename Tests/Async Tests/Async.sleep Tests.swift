import Async
import Async_Test_Support
import Standard_Library_Extensions_Test_Support
import Synchronization
import Testing

private final class Steps: Clock {
    struct Instant: InstantProtocol {
        var passed = Duration.zero

        func advanced(by duration: Duration) -> Self { Self(passed: passed + duration) }
        func duration(to other: Self) -> Duration { other.passed - passed }
        static func < (left: Self, right: Self) -> Bool { left.passed < right.passed }
    }

    // SAFETY: a clock answers its present time synchronously, so an actor cannot hold it.
    let taken = Mutex<[Duration]>([])

    var now: Instant { Instant(passed: taken.withLock { $0.reduce(.zero, +) }) }
    var minimumResolution: Duration { .zero }

    func sleep(until deadline: Instant, tolerance: Duration?) async throws {
        let step = now.duration(to: deadline)
        taken.withLock { $0.append(step) }
    }
}

@Suite(.hang)
struct `Async.sleep Tests` {
    static let century = Duration.seconds(3_155_760_000)

    @Test(
        arguments: [
            (.seconds(-1), [.zero]), (.zero, [.zero]), (.seconds(2), [.seconds(2)]), (century, [century]),
            (century + .seconds(1), [century, .seconds(1)]), (century * 2, [century, century]),
        ] as [(Duration, [Duration])]
    )
    func `a sleep is made of steps of at most a century`(duration: Duration, steps: [Duration]) async {
        let clock = Steps()
        #expect(await Async.sleep(for: duration, clock: clock))
        #expect(clock.taken.withLock { $0 } == steps)
    }

    @Test
    func `a sleep that is cancelled says that it did not end`() async {
        let sleeping = Task { await Async.sleep(for: .seconds(3_600), clock: Async.Test.Clock()) }
        sleeping.cancel()
        #expect(await !sleeping.value)
    }
}
