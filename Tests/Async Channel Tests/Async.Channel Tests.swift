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

    private final class Count: Sendable { let total = Atomic(0) }

    private struct Token: ~Copyable, Sendable {

        let drops: Count

        deinit { drops.total.add(1, ordering: .relaxed) }
    }

    private final class Plain { var value = 0 }

    private func task<Value: ~Copyable & Sendable, Result: Sendable>(
        _ value: consuming Value,
        _ body: @escaping @Sendable (consuming Value) async -> Result
    ) -> Task<Result, Never> {
        let slot = Ownership.Slot(value)
        return Task { await body(slot.take(__unchecked: ())) }
    }

    private func waiting<Value: ~Copyable & Sendable, Result: Sendable>(
        _ value: consuming Value,
        _ body: @escaping @Sendable (consuming Value) async -> Result
    ) -> Task<Result, Never> {
        let slot = Ownership.Slot(value)
        return Task.immediate { await body(slot.take(__unchecked: ())) }
    }

    @Sendable private func fill(_ sender: consuming Numbers.Sender) async {
        for value in 0..<1000 { _ = await sender.send(value) }
        sender.finish()
    }

    private func failure(_ receiver: inout Numbers.Receiver) async -> Numbers.Interruption? {
        do throws(Numbers.Interruption) {
            _ = try await receiver.next()
            return nil
        } catch { return error }
    }

    private func refusal(_ sent: consuming Numbers.Sent) -> (Int, Numbers.Refusal)? {
        switch sent {
        case .sent: nil
        case .refused(let value, let refusal): (value, refusal)
        }
    }

    @Suite(.hang) struct `Async.Channel Tests` {

        @Test(arguments: [0, 1, 4, 1_000_000] as [Cardinal])
        func `values arrive in order, then the end, and the end stays`(capacity: Cardinal) async throws {
            let ends = Numbers.ends(capacity: capacity)
            var receiver = ends.receiver
            let sending = task(ends.sender, fill)
            for expected in 0..<1000 {
                let value = try await receiver.next()
                #expect(value == expected)
            }
            for _ in 0..<3 {
                let value = try await receiver.next()
                #expect(value == nil)
            }
            await sending.value
        }

        @Test(arguments: [0, 1, 4] as [Cardinal])
        func `a send beyond the capacity waits, and gives its value back when cancelled`(capacity: Cardinal) async throws {
            let ends = Numbers.ends(capacity: capacity)
            let sender = ends.sender
            var receiver = ends.receiver
            for value in 0..<Int(clamping: capacity) { #expect(refusal(await sender.send(value)) == nil) }
            let sending = waiting(sender) { sender in
                let refused = refusal(await sender.send(99))
                sender.finish()
                return refused.map { $0.0 == 99 && $0.1 == .cancelled }
            }
            sending.cancel()
            #expect(await sending.value == true)
            var count = 0
            while try await receiver.next() != nil { count += 1 }
            #expect(count == Int(clamping: capacity))
        }

        @Test func `an offer never waits: it is refused when no place is free`() async throws {
            let ends = Numbers.ends(capacity: 1)
            var receiver = ends.receiver
            #expect(refusal(ends.sender.offer(1)) == nil)
            let refused = refusal(ends.sender.offer(2))
            #expect(refused?.0 == 2)
            #expect(refused?.1 == .full)
            let value = try await receiver.next()
            #expect(value == 1)
            #expect(refusal(ends.sender.offer(3)) == nil)
        }

        @Test func `without a limit, an offer is always kept, and a poll takes what is there`() async throws {
            let ends = Numbers.unbounded()
            var receiver = ends.receiver
            var value = receiver.poll()
            #expect(value == nil)
            for value in 0..<1000 { #expect(refusal(ends.sender.offer(value)) == nil) }
            ends.sender.finish()
            for expected in 0..<1000 {
                value = receiver.poll()
                #expect(value == expected)
            }
            value = receiver.poll()
            #expect(value == nil)
            value = try await receiver.next()
            #expect(value == nil)
        }

        @Test(arguments: [0, 1] as [Cardinal])
        func `a poll lets a waiting send through`(capacity: Cardinal) async {
            let ends = Numbers.ends(capacity: capacity)
            var receiver = ends.receiver
            let sender = ends.sender
            for value in 0..<Int(clamping: capacity) { #expect(refusal(sender.offer(value)) == nil) }
            for value in Int(clamping: capacity)..<100 {
                let sending = waiting(sender.another()) { sender in
                    let isSent = refusal(await sender.send(value)) == nil
                    sender.finish()
                    return isSent
                }
                #expect(receiver.poll() == value - Int(clamping: capacity))
                #expect(await sending.value)
            }
            sender.finish()
        }

        @Test func `without a place, an offer goes to a receiver that waits`() async {
            let ends = Numbers.ends(capacity: 0)
            #expect(refusal(ends.sender.offer(1))?.1 == .full)
            let receiving = waiting(ends.receiver) { receiver in
                var receiver = receiver
                do throws(Numbers.Interruption) { return try await receiver.next() } catch { return nil }
            }
            #expect(refusal(ends.sender.offer(7)) == nil)
            #expect(await receiving.value == 7)
        }

        @Test(arguments: [0, 1, 4] as [Cardinal])
        func `a dropped sender is a cut, never an end`(capacity: Cardinal) async {
            let ends = Numbers.ends(capacity: capacity)
            let receiving = waiting(ends.receiver) { receiver in
                var receiver = receiver
                var failures: [Numbers.Interruption?] = []
                for _ in 0..<3 { failures.append(await failure(&receiver)) }
                return failures
            }
            let sender = ends.sender
            _ = consume sender
            #expect(await receiving.value == [.cut, .cut, .cut])
        }

        @Test func `a cut and a failure come after the values`() async throws {
            let ends = Numbers.ends(capacity: 4)
            var receiver = ends.receiver
            _ = ends.sender.offer(1)
            ends.sender.fail(Stop())
            let value = try await receiver.next()
            #expect(value == 1)
            #expect(await failure(&receiver) == .failed(Stop()))
        }

        @Test func `the channel ends when the last sender ends, and one that was cut is not hidden`() async {
            let ends = Numbers.ends(capacity: 1)
            var receiver = ends.receiver
            do { _ = ends.sender.another() }
            _ = ends.sender.offer(1)
            #expect(await failure(&receiver) == nil)
            ends.sender.finish()
            #expect(await failure(&receiver) == .cut)
        }

        @Test(arguments: [0, 1, 4] as [Cardinal])
        func `a dropped receiver gives a waiting sender its value back`(capacity: Cardinal) async {
            let ends = Numbers.ends(capacity: capacity)
            let sender = ends.sender
            for value in 0..<Int(clamping: capacity) { #expect(refusal(sender.offer(value)) == nil) }
            let sending = waiting(sender.another()) { sender in
                let refused = refusal(await sender.send(7))
                sender.finish()
                return refused.map { $0.0 == 7 && $0.1 == .closed }
            }
            let receiver = ends.receiver
            _ = consume receiver
            #expect(await sending.value == true)
            #expect(refusal(sender.offer(8))?.1 == .closed)
        }

        @Test(arguments: [0, 1, 4] as [Cardinal])
        func `a next that waits ends when it is cancelled`(capacity: Cardinal) async {
            let ends = Numbers.ends(capacity: capacity)
            let slot = Ownership.Slot(ends.receiver)
            let waiting = Task.immediate {
                var receiver = slot.take(__unchecked: ())
                return await failure(&receiver)
            }
            waiting.cancel()
            #expect(await waiting.value == .cancelled)
            ends.sender.finish()
        }

        @Test(arguments: [0, 1, 4] as [Cardinal])
        func `a cancelled next loses no value`(capacity: Cardinal) async {
            let ends = Numbers.ends(capacity: capacity)
            let sending = task(ends.sender) { sender in
                for value in 0..<2000 {
                    _ = await sender.send(value)
                }
                sender.finish()
            }
            let slot = Ownership.Slot(ends.receiver)
            var got: [Int] = []
            var round = 0
            var ended = false
            while !ended {
                let one = Task { () -> Result<Int?, Numbers.Interruption> in
                    var receiver = slot.take(__unchecked: ())
                    let result: Result<Int?, Numbers.Interruption>
                    do throws(Numbers.Interruption) { result = .success(try await receiver.next()) } catch { result = .failure(error) }
                    slot.store(__unchecked: receiver)
                    return result
                }
                round += 1
                if round % 3 != 0 { one.cancel() }
                switch await one.value {
                case .success(let value?): got.append(value)
                case .success(nil): ended = true
                case .failure(let error): #expect(error == .cancelled)
                }
            }
            await sending.value
            #expect(got == Array(0..<2000))
        }

        @Test(arguments: [0, 1, 4] as [Cardinal])
        func `every value is dropped exactly once`(capacity: Cardinal) async throws {
            let drops = Count()
            let ends = Async.Channel<Token, Never>.ends(capacity: capacity)
            var receiver = ends.receiver
            let sending = task(ends.sender) { sender in
                for _ in 0..<100 { _ = await sender.send(Token(drops: drops)) }
            }
            for _ in 0..<40 { _ = try await receiver.next() }
            _ = consume receiver
            await sending.value
            #expect(drops.total.load(ordering: .relaxed) == 100)
        }

        @Test(arguments: [0, 1] as [Cardinal])
        func `a value that is not Sendable crosses`(capacity: Cardinal) async throws {
            let ends = Async.Channel<Plain, Never>.ends(capacity: capacity)
            var receiver = ends.receiver
            let sending = task(ends.sender) { sender in
                let plain = Plain()
                plain.value = 5
                _ = await sender.send(plain)
                sender.finish()
            }
            let plain = try #require(try await receiver.next())
            await sending.value
            let value = await Task {
                plain.value += 1
                return plain.value
            }.value
            #expect(value == 6)
        }

        @Test(arguments: [0, 1, 4] as [Cardinal])
        func `four senders at once lose and double nothing`(capacity: Cardinal) async throws {
            let ends = Numbers.ends(capacity: capacity)
            var receiver = ends.receiver
            let tasks = [task(ends.sender.another(), fill), task(ends.sender.another(), fill), task(ends.sender.another(), fill), task(ends.sender, fill)]
            var counts = [Int](repeating: 0, count: 1000)
            while let value = try await receiver.next() { counts[value] += 1 }
            for task in tasks { await task.value }
            #expect(counts.allSatisfy { $0 == 4 })
        }

        @Test func `a dropped receiver drops the held values at once, while a sender stays`() {
            let drops = Count()
            let ends = Async.Channel<Token, Never>.unbounded()
            for _ in 0..<3 { _ = ends.sender.push(Token(drops: drops)) }
            do { _ = consume ends.receiver }
            #expect(drops.total.load(ordering: .relaxed) == 3)
            let isAwaited = ends.sender.isAwaited
            #expect(!isAwaited)
        }
    }
#endif
