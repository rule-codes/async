import Synchronization
import Testing

@testable import Async

@Suite(.timeLimit(.minutes(1)))
struct `Async.Bell Tests` {
    @Test func `a ring ends the wait, no earlier than the least time, and two rings close together end one wait`() async {
        let bell = Async.Bell()
        let clock = ContinuousClock()
        bell.ring()
        bell.ring()
        let first = clock.now
        await bell.wait(.seconds(30), least: .milliseconds(300), clock: clock)
        let rung = first.duration(to: clock.now)
        #expect(rung >= .milliseconds(300))
        #expect(rung < .seconds(10))
        let second = clock.now
        await bell.wait(.milliseconds(500), least: .zero, clock: clock)
        #expect(second.duration(to: clock.now) >= .milliseconds(500))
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
        bell.ring()
        let waiting = Task.immediate { await bell.wait(.seconds(Int64.max), least: Duration(attoseconds: .max), clock: ContinuousClock()) }
        waiting.cancel()
        await waiting.value
    }

    @Test func `a ring that comes while a rung wait runs out ends with that wait`() async {
        let bell = Async.Bell()
        bell.ring()
        await bell.wait(.seconds(1), least: .seconds(1), clock: Ringing(bell: bell, now: ContinuousClock().now))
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
    let now: ContinuousClock.Instant
    var minimumResolution: Duration { .zero }

    func sleep(until deadline: ContinuousClock.Instant, tolerance: Duration?) async throws {
        bell.ring()
        bell.ring()
    }
}
