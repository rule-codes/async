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

    private func task<Value: ~Copyable & Sendable, Result: Sendable>(
        _ value: consuming Value,
        _ body: @escaping @Sendable (consuming Value) async -> Result
    ) -> Task<Result, Never> {
        let slot = Ownership.Slot(value)
        return Task { await body(slot.take(__unchecked: ())) }
    }

    private func drain(_ shared: Numbers.Receiver.Shared) async -> [Int] {
        var got: [Int] = []
        do throws(Numbers.Interruption) {
            while let value = try await shared.next() { got.append(value) }
        } catch {}
        return got
    }

    private func one(_ shared: Numbers.Receiver.Shared) -> Task<Result<Int?, Numbers.Interruption>, Never> {
        Task {
            do throws(Numbers.Interruption) {
                return .success(try await shared.next())
            } catch { return .failure(error) }
        }
    }

    @Suite(.hang) struct `Async.Channel.Receiver.Shared Tests` {

        @Test(arguments: [0, 1, 4, 1_000_000] as [Cardinal])
        func `every value reaches exactly one receiver, in each sender's order`(capacity: Cardinal) async {
            let ends = Numbers.ends(capacity: capacity)
            var sending: [Task<Void, Never>] = []
            for base in stride(from: 0, to: 4000, by: 1000) {
                sending.append(
                    task(ends.sender.another()) { sender in
                        for value in base..<(base + 500) { _ = await sender.send(value) }
                        sender.finish()
                    }
                )
            }
            ends.sender.finish()
            let shared = ends.receiver.share()
            let receiving = (0..<3).map { _ in Task { await drain(shared) } }
            for one in sending { await one.value }
            var all: [Int] = []
            for one in receiving {
                let got = await one.value
                for base in 0..<4 {
                    let own = got.filter { $0 / 1000 == base }
                    #expect(own == own.sorted())
                }
                all += got
            }
            #expect(all.sorted() == (0..<4).flatMap { base in (0..<500).map { base * 1000 + $0 } })
        }

        @Test func `receivers are served in the order they asked`() async throws {
            let ends = Numbers.unbounded()
            let shared = ends.receiver.share()
            let first = one(shared)
            await Async.Test.interleave(100)
            let second = one(shared)
            await Async.Test.interleave(100)
            _ = ends.sender.offer(1)
            _ = ends.sender.offer(2)
            #expect(await first.value == .success(1))
            #expect(await second.value == .success(2))
        }

        @Test func `a receiver is ready while an element is held and once the channel has ended`() {
            var ends = Numbers.unbounded()
            #expect([ends.receiver.isReady] == [false])
            _ = ends.sender.offer(1)
            #expect([ends.receiver.isReady] == [true])
            #expect(ends.receiver.poll() == 1)
            #expect([ends.receiver.isReady] == [false])
            let shared = ends.receiver.share()
            _ = ends.sender.offer(2)
            _ = ends.sender.offer(3)
            #expect(shared.poll() == 2)
            #expect(shared.isReady)
            ends.sender.finish()
            #expect(shared.poll() == 3)
            #expect(shared.isReady)
        }

        @Test func `a receiver is ready while a sender waits with an element`() async {
            let ends = Numbers.ends(capacity: 0)
            let shared = ends.receiver.share()
            let sending = task(ends.sender) { sender in
                _ = await sender.send(4)
                sender.finish()
            }
            while !shared.isReady { await Async.Test.interleave() }
            #expect(shared.poll() == 4)
            await sending.value
        }

        @Test func `a sender is awaited while a receiver waits, until an element or a cancellation comes`() async {
            let ends = Numbers.unbounded()
            let shared = ends.receiver.share()
            #expect([ends.sender.isAwaited] == [false])
            let first = one(shared)
            while !ends.sender.isAwaited { await Async.Test.interleave() }
            #expect(!shared.isReady)
            _ = ends.sender.offer(1)
            #expect([ends.sender.isAwaited] == [false])
            #expect(await first.value == .success(1))
            let second = one(shared)
            while !ends.sender.isAwaited { await Async.Test.interleave() }
            second.cancel()
            #expect(await second.value == .failure(.cancelled))
            #expect([ends.sender.isAwaited] == [false])
        }

        @Test func `a receiver that waits hears that the last sender finished`() async {
            let ends = Numbers.unbounded()
            let shared = ends.receiver.share()
            let waiting = one(shared)
            while !ends.sender.isAwaited { await Async.Test.interleave() }
            ends.sender.finish()
            #expect(await waiting.value == .success(nil))
        }

        @Test func `a sender is awaited while the single receiver waits`() async {
            let ends = Numbers.unbounded()
            let receiving = task(ends.receiver) { receiver in
                var receiver = receiver
                do throws(Numbers.Interruption) { return try await receiver.next() } catch { return nil }
            }
            while !ends.sender.isAwaited { await Async.Test.interleave() }
            _ = ends.sender.offer(6)
            #expect(await receiving.value == 6)
        }

        @Test func `cancelling a waiting receiver does not end the channel`() async {
            let ends = Numbers.unbounded()
            let shared = ends.receiver.share()
            let first = one(shared)
            await Async.Test.interleave(100)
            let second = one(shared)
            await Async.Test.interleave(100)
            first.cancel()
            #expect(await first.value == .failure(.cancelled))
            _ = ends.sender.offer(7)
            #expect(await second.value == .success(7))
        }

        @Test func `a receiver cancelled before it asks takes nothing`() async {
            let ends = Numbers.unbounded()
            _ = ends.sender.offer(3)
            let shared = ends.receiver.share()
            let cancelled = Task {
                while !Task.isCancelled { await Async.Test.interleave(1) }
                do throws(Numbers.Interruption) {
                    _ = try await shared.next()
                    return false
                } catch { return error == .cancelled }
            }
            cancelled.cancel()
            #expect(await cancelled.value)
            #expect(shared.poll() == 3)
        }

        @Test func `a value offered while its receiver is cancelled is never lost`() async {
            for round in 0..<300 {
                let ends = Numbers.unbounded()
                let shared = ends.receiver.share()
                let asking = one(shared)
                if round.isMultiple(of: 2) { await Async.Test.interleave(1) }
                let cancelling = Task { asking.cancel() }
                _ = ends.sender.offer(round)
                await cancelling.value
                switch await asking.value {
                case .success(let value): #expect(value == round)
                case .failure: #expect(shared.poll() == round)
                }
            }
        }

        @Test func `an end and a failure come after the held values, to every receiver`() async {
            let finished = Numbers.unbounded()
            _ = finished.sender.offer(1)
            _ = finished.sender.offer(2)
            finished.sender.finish()
            let first = finished.receiver.share()
            #expect(await drain(first) == [1, 2])
            #expect(await one(first).value == .success(nil))

            let failing = Numbers.unbounded()
            let shared = failing.receiver.share()
            let waiting = [one(shared), one(shared)]
            await Async.Test.interleave(100)
            failing.sender.fail(Stop())
            for each in waiting { #expect(await each.value == .failure(.failed(Stop()))) }

            let held = Numbers.unbounded()
            _ = held.sender.offer(5)
            held.sender.fail(Stop())
            let after = held.receiver.share()
            #expect(await one(after).value == .success(5))
            #expect(await one(after).value == .failure(.failed(Stop())))
        }

        @Test func `the channel is closed once the last shared handle is gone`() async {
            let ends = Numbers.unbounded()
            do {
                let shared = ends.receiver.share()
                #expect(shared.poll() == nil)
            }
            switch ends.sender.offer(1) {
            case .sent: Issue.record("an offer to a closed channel was kept")
            case .refused(_, let refusal): #expect(refusal == .closed)
            }
        }
    }
#endif
