import Async_Deadline
import Async_Promise
import Async_Test_Support
import Testing

@Suite struct `Async.Deadline Tests` {
    @Test
    func `work that finishes within the limit gives its own value`() async {
        let value = await Async.Deadline.value(within: .seconds(10), otherwise: 0) { 42 }
        #expect(value == 42)
    }

    @Test
    func `work that ignores cancellation and never finishes gives the fallback at the limit`() async {
        let release = Async.Gate()
        let clock = ContinuousClock()
        let started = clock.now
        let value = await Async.Deadline.value(within: .milliseconds(100), otherwise: 0) {
            await release.wait()
            return 42
        }
        #expect(value == 0)
        #expect(clock.now - started < .seconds(5))
        release.open()
    }

    @Test
    func `a cancelled caller gets the fallback at once, without waiting for the work`() async {
        let release = Async.Gate()
        let caller = Task {
            await Async.Deadline.value(within: .seconds(60), otherwise: 0) {
                await release.wait()
                return 42
            }
        }
        caller.cancel()
        #expect(await caller.value == 0)
        release.open()
    }
}
