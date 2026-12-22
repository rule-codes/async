import Async
import Testing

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
}
