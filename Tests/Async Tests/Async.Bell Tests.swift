import Async_Test_Support
import Standard_Library_Extensions_Test_Support
import Synchronization
import Testing

@testable import Async

@Suite(.hang)
struct `Async.Bell Tests` {
    @Test func `a ring ends the wait, no earlier than the least time, and two rings close together end one wait`() async {
        let bell = Async.Bell()
        let clock = Async.Test.Clock()
        bell.ring()
        bell.ring()
        await bell.wait(.seconds(30), least: .milliseconds(300), clock: clock)
        #expect(clock.now == .init(passed: .milliseconds(300)))
        #expect(!bell.state.withLock { $0.rung })
        await bell.wait(.milliseconds(500), least: .zero, clock: clock)
        #expect(clock.now == .init(passed: .milliseconds(800)))
    }

    @Test func `a second wait on one bell ends the first, and a ring ends the second`() async {
        let bell = Async.Bell()
        let first = Task.immediate { await bell.rung() }
        let second = Task.immediate { await bell.rung() }
        await first.value
        bell.ring()
        await second.value
    }

    @Test func `a wait takes times longer than its clock can count`() async {
        let bell = Async.Bell()
        let clock = Async.Test.Clock(holds: .zero)
        bell.ring()
        let waiting = Task.immediate { await bell.wait(.seconds(Int64.max), least: Duration(attoseconds: .max), clock: clock) }
        var asks = clock.asks.makeAsyncIterator()
        let steps = [await asks.next(), await asks.next()]
        #expect(steps == [.seconds(3_155_760_000), .seconds(3_155_760_000)])
        waiting.cancel()
        await waiting.value
    }

    @Test func `a ring that comes while a rung wait runs out ends with that wait`() async {
        let bell = Async.Bell()
        bell.ring()
        await bell.wait(.seconds(1), least: .seconds(1), clock: Ringing(bell: bell))
        #expect(!bell.state.withLock { $0.rung })
    }

    @Test func `a ring before the wait ends that wait and is spent`() async {
        let bell = Async.Bell()
        bell.ring()
        await bell.rung()
        #expect(!bell.state.withLock { $0.rung })
    }
}

private struct Ringing: Clock {
    let bell: Async.Bell
    let now = Async.Test.Clock.Instant()
    var minimumResolution: Duration { .zero }

    func sleep(until deadline: Async.Test.Clock.Instant, tolerance: Duration?) async throws {
        bell.ring()
        bell.ring()
    }
}
