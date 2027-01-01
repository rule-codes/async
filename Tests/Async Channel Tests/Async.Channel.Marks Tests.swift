#if Deque
    import Async
    import Async_Channel
    import Async_Test_Support
    import Iterator
    import Ownership
    import Synchronization
    import Standard_Library_Extensions_Test_Support
    import Testing

    private struct Stop: Swift.Error, Hashable {}

    private typealias Numbers = Async.Channel<Int, Stop>

    private final class Calls: Sendable {
        let free = Atomic(0)
        let closed = Atomic(0)

        var counts: [Int] { [free.load(ordering: .relaxed), closed.load(ordering: .relaxed)] }

        func record(_ room: Numbers.Room) {
            switch room {
            case .free: free.add(1, ordering: .relaxed)
            case .closed: closed.add(1, ordering: .relaxed)
            }
        }
    }

    private func goesOn(_ pushed: consuming Numbers.Pushed) -> Bool {
        switch pushed {
        case .ready: true
        case .full, .closed: false
        }
    }

    private func accepted(_ sent: consuming Numbers.Sent) -> Bool {
        switch sent {
        case .sent: true
        case .refused: false
        }
    }

    @Suite(.hang) struct `Async.Channel.Marks Tests` {

        @Test func `a producer stops above the high mark and goes on below the low one`() throws {
            let ends = Numbers.ends(marks: try #require(Numbers.Marks(low: 2, high: 4)))
            var receiver = ends.receiver
            for value in 0..<4 { #expect(goesOn(ends.sender.push(value))) }
            #expect(!goesOn(ends.sender.push(4)))
            #expect(!accepted(ends.sender.offer(5)))
            let calls = Calls()
            ends.sender.watch { calls.record($0) }
            for expected in 0..<3 {
                let value = receiver.poll()
                #expect(value == expected)
                #expect(calls.counts == [0, 0])
            }
            let value = receiver.poll()
            #expect(value == 3)
            #expect(calls.counts == [1, 0])
            _ = receiver.poll()
            #expect(calls.counts == [1, 0])
            #expect(goesOn(ends.sender.push(6)))
        }

        @Test func `a waiting send resumes below the low mark`() async throws {
            let ends = Numbers.ends(marks: try #require(Numbers.Marks(low: 1, high: 2)))
            var receiver = ends.receiver
            let sender = ends.sender
            for value in 0..<3 { _ = await sender.send(value) }
            let waiting = Task { [sender = sender.another()] in
                _ = await sender.send(3)
            }
            sender.finish()
            await Async.Test.interleave(100)
            for expected in 0..<4 {
                let value = try await receiver.next()
                #expect(value == expected)
            }
            await waiting.value
        }

        @Test func `every waiting send that finds room resumes`() async throws {
            let ends = Numbers.ends(marks: try #require(Numbers.Marks(low: 1, high: 4)))
            var receiver = ends.receiver
            let sender = ends.sender
            for value in 0..<5 { _ = sender.push(value) }
            let waiting = (5..<7).map { value in
                Task { [sender = sender.another()] in
                    _ = await sender.send(value)
                }
            }
            sender.finish()
            await Async.Test.interleave(100)
            var received: [Int] = []
            for _ in 0..<7 {
                if let value = try await receiver.next() { received.append(value) }
            }
            for send in waiting { await send.value }
            #expect(received.sorted() == Array(0..<7))
        }

        @Test func `a size for each value measures what is held`() throws {
            let ends = Numbers.ends(marks: try #require(Numbers.Marks(low: 4, high: 10))) { Cardinal(UInt($0)) }
            var receiver = ends.receiver
            #expect(goesOn(ends.sender.push(6)))
            #expect(goesOn(ends.sender.push(4)))
            #expect(!goesOn(ends.sender.push(3)))
            let calls = Calls()
            ends.sender.watch { calls.record($0) }
            _ = receiver.poll()
            #expect(calls.counts == [0, 0])
            _ = receiver.poll()
            #expect(calls.counts == [1, 0])
        }

        @Test func `marks whose low one is above the high one are none, and equal marks are`() {
            #expect(Numbers.Marks(low: 2, high: 1) == nil)
            #expect(Numbers.Marks(low: 1, high: 1)?.high == 1)
        }

        @Test func `sizes whose sum is beyond the largest number are held and given back`() throws {
            let marks = try #require(Numbers.Marks(low: 1, high: Cardinal(UInt.max)))
            let ends = Numbers.ends(marks: marks) { _ in Cardinal(UInt.max) }
            var receiver = ends.receiver
            #expect(goesOn(ends.sender.push(0)))
            #expect(!goesOn(ends.sender.push(1)))
            #expect(!goesOn(ends.sender.push(2)))
            for expected in 0..<3 {
                #expect(!accepted(ends.sender.offer(9)))
                let value = receiver.poll()
                #expect(value == expected)
            }
            #expect(accepted(ends.sender.offer(3)))
        }

        @Test func `a waiting send is measured once and counts by its size`() async throws {
            let measured = Calls()
            let marks = try #require(Numbers.Marks(low: 3, high: 3))
            let ends = Numbers.ends(marks: marks) { value in
                measured.record(.free)
                return Cardinal(UInt(value))
            }
            var receiver = ends.receiver
            #expect(!goesOn(ends.sender.push(4)))
            let waiting = Task.immediate { [sender = ends.sender.another()] in accepted(await sender.send(5)) }
            var value = receiver.poll()
            #expect(value == 4)
            #expect(await waiting.value)
            #expect(measured.counts == [2, 0])
            #expect(!accepted(ends.sender.offer(1)))
            value = receiver.poll()
            #expect(value == 5)
            #expect(accepted(ends.sender.offer(1)))
        }

        @Test func `a watch with room is called at once, and only once`() throws {
            let ends = Numbers.ends(marks: try #require(Numbers.Marks(low: 1, high: 1)))
            var receiver = ends.receiver
            let calls = Calls()
            let watch = ends.sender.watch { calls.record($0) }
            #expect(calls.counts == [1, 0])
            #expect(!watch.withdraw())
            _ = ends.sender.push(1)
            _ = receiver.poll()
            #expect(calls.counts == [1, 0])
        }

        @Test func `a withdrawn watch is never called`() {
            let ends = Numbers.ends(capacity: 1)
            var receiver = ends.receiver
            _ = ends.sender.push(1)
            let calls = Calls()
            let watch = ends.sender.watch { calls.record($0) }
            #expect(watch.withdraw())
            #expect(!watch.withdraw())
            _ = receiver.poll()
            #expect(calls.counts == [0, 0])
        }

        @Test func `a watch withdrawn while it is due is not called`() {
            let ends = Numbers.ends(capacity: 1)
            var receiver = ends.receiver
            _ = ends.sender.push(1)
            let calls = Calls()
            // SAFETY: a callback is synchronous and Sendable, and must read the watch registered after it.
            let held = Mutex<Numbers.Watch?>(nil)
            let answers = Calls()
            ends.sender.watch { _ in
                if held.withLock({ $0?.withdraw() }) == true { answers.record(.free) }
            }
            let due = ends.sender.watch { calls.record($0) }
            held.withLock { $0 = due }
            _ = receiver.poll()
            #expect(calls.counts == [0, 0])
            #expect(answers.counts == [1, 0])
        }

        @Test func `a watch hears once that the channel closed`() {
            let calls = Calls()
            let ends = Numbers.ends(capacity: 1)
            _ = ends.sender.push(1)
            ends.sender.watch { calls.record($0) }
            do { _ = consume ends.receiver }
            #expect(calls.counts == [0, 1])
            ends.sender.watch { calls.record($0) }
            #expect(calls.counts == [0, 2])
            switch ends.sender.push(2) {
            case .closed(let value): #expect(value == 2)
            case .ready, .full: Issue.record("a push to a closed channel was taken")
            }
        }

        @Test func `without a place, a watch is called when a receiver waits`() async {
            let ends = Numbers.ends(capacity: 0)
            let calls = Calls()
            ends.sender.watch { calls.record($0) }
            #expect(calls.counts == [0, 0])
            let shared = ends.receiver.share()
            let asking = Task { do throws(Numbers.Interruption) { return try await shared.next() } catch { return nil } }
            while calls.counts == [0, 0] { await Async.Test.interleave(1) }
            #expect(goesOn(ends.sender.push(9)) == false)
            #expect(await asking.value == 9)
            #expect(calls.counts == [1, 0])
        }

        @Test func `a watch hears that the channel closed when its last sender ends`() {
            let calls = Calls()
            let ends = Numbers.ends(capacity: 1)
            let receiver = ends.receiver
            _ = ends.sender.push(1)
            ends.sender.watch { calls.record($0) }
            ends.sender.finish()
            #expect(calls.counts == [0, 1])
            let isReady = receiver.isReady
            #expect(isReady)
        }

        @Test func `a withdrawn watch is let go at the next watch`() {
            let ends = Numbers.ends(capacity: 1)
            _ = ends.sender.push(1)
            weak var withdrawn: Numbers.Watch?
            do {
                let watch = ends.sender.watch { _ in }
                withdrawn = watch
                #expect(watch.withdraw())
            }
            #expect(withdrawn != nil)
            ends.sender.watch { _ in }
            #expect(withdrawn == nil)
        }

        @Test func `without a place, a watch is called when the single receiver waits`() async {
            let ends = Numbers.ends(capacity: 0)
            let calls = Calls()
            ends.sender.watch { calls.record($0) }
            let slot = Ownership.Slot(ends.receiver)
            let waiting = Task.immediate { () -> Int? in
                guard var receiver = slot.take() else { return nil }
                do throws(Numbers.Interruption) { return try await receiver.next() } catch { return nil }
            }
            #expect(calls.counts == [1, 0])
            #expect(goesOn(ends.sender.push(9)) == false)
            #expect(await waiting.value == 9)
        }
    }
#endif
