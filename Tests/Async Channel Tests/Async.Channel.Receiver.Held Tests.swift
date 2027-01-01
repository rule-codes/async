#if Deque
    import Async
    import Async_Channel
    import Async_Test_Support
    import Iterator
    import Ownership
    import Standard_Library_Extensions_Test_Support
    import Testing

    private struct Stop: Swift.Error, Hashable {}

    private typealias Numbers = Async.Channel<Int, Stop>

    private final class Holder: Sendable {
        let held: Numbers.Receiver.Held

        init(_ held: consuming Numbers.Receiver.Held) { self.held = held }
    }

    @Suite(.hang) struct `Async.Channel.Receiver.Held Tests` {

        @Test func `a held receiver takes the values and then the end`() async throws {
            let ends = Numbers.unbounded()
            let holder = Holder(ends.receiver.hold())
            _ = ends.sender.offer(1)
            _ = ends.sender.offer(2)
            ends.sender.finish()
            let ready = holder.held.isReady
            #expect(ready)
            let first = holder.held.poll()
            #expect(first == 1)
            let second = try await holder.held.next()
            #expect(second == 2)
            let after = try await holder.held.next()
            #expect(after == nil)
        }

        @Test func `a held receiver that abandons refuses a waiting sender and every later one`() async {
            let ends = Numbers.ends(capacity: 0)
            let holder = Holder(ends.receiver.hold())
            let later = ends.sender.another()
            let slot = Ownership.Slot(ends.sender)
            let sending = Task {
                let sender = slot.take(__unchecked: ())
                let sent = await sender.send(4)
                sender.finish()
                switch consume sent {
                case .sent: return false
                case .refused(_, let refusal): return refusal == .closed
                }
            }
            while !holder.held.isReady { await Async.Test.interleave() }
            holder.held.abandon()
            #expect(await sending.value)
            switch later.offer(5) {
            case .sent: Issue.record("an offer to a closed channel was kept")
            case .refused(_, let refusal): #expect(refusal == .closed)
            }
        }

        @Test func `a receiver that waits when the channel is abandoned gets the end of the last sender`() async {
            let ends = Numbers.ends(capacity: 0)
            let holder = Holder(ends.receiver.hold())
            let slot = Ownership.Slot(ends.sender)
            let ending = Task {
                let sender = slot.take(__unchecked: ())
                while !sender.isAwaited { await Async.Test.interleave() }
                holder.held.abandon()
                sender.fail(Stop())
            }
            do throws(Numbers.Interruption) {
                _ = try await holder.held.next()
                Issue.record("the failure did not reach the receiver")
            } catch { #expect(error == .failed(Stop())) }
            await ending.value
        }

        @Test func `the channel is closed once the held receiver is gone`() {
            let ends = Numbers.unbounded()
            do {
                let held = ends.receiver.hold()
                let element = held.poll()
                #expect(element == nil)
            }
            switch ends.sender.offer(1) {
            case .sent: Issue.record("an offer to a closed channel was kept")
            case .refused(_, let refusal): #expect(refusal == .closed)
            }
        }
    }
#endif
