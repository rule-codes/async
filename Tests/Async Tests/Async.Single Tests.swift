import Async
import Async_Test_Support
import Standard_Library_Extensions_Test_Support
import Synchronization
import Testing

@Suite(.hang)
struct `Async.Single Tests` {
    @Test func `work beside the caller does not hold it, and a second begins only once the first has ended`() async {
        let single = Async.Single()
        let bell = Async.Bell()
        // SAFETY: the synchronous closures that the test runs count into one value.
        let ran = Mutex(0)
        let first = single.begin {
            await bell.wait(.seconds(30), least: .zero, clock: Async.Test.Clock())
            ran.withLock { $0 += 1 }
        }
        #expect(first != nil)
        #expect(single.busy)
        #expect(single.begin { ran.withLock { $0 += 10 } } == nil)
        bell.ring()
        await first?.value
        #expect(!single.busy)
        await single.begin { ran.withLock { $0 += 100 } }?.value
        #expect(ran.withLock { $0 } == 101)
    }
}
