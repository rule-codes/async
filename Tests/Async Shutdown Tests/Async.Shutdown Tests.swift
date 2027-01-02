import Async
import Async_Promise
import Async_Test_Support
import Synchronization
import Testing

@testable import Async_Shutdown

@Suite
struct `Async.Shutdown Tests` {

    final class Count: Sendable {
        let value = Atomic(0)
        func add() { value.add(1, ordering: .sequentiallyConsistent) }
        var now: Int { value.load(ordering: .sequentiallyConsistent) }
    }

    enum Failure: Swift.Error { case stated }

    struct Failing: AsyncSequence, AsyncIteratorProtocol {
        func makeAsyncIterator() -> Self { self }
        mutating func next(isolation actor: isolated (any Actor)?) async throws(Failure) -> Int? { throw .stated }
        mutating func next() async throws(Failure) -> Int? { throw .stated }
    }

    struct Waiting: AsyncSequence, AsyncIteratorProtocol {
        func makeAsyncIterator() -> Self { self }
        mutating func next() async throws -> Int? {
            await Async.Test.cancelled()
            throw CancellationError()
        }
    }

    struct Late: AsyncSequence, AsyncIteratorProtocol {
        let answers: AsyncStream<Int>
        func makeAsyncIterator() -> Self { self }
        mutating func next() async -> Int? {
            await Async.Test.cancelled()
            return await Task { [answers] in await answers.first { _ in true } }.value
        }
    }

    struct Heard: AsyncSequence, AsyncIteratorProtocol {
        let started: Async.Gate
        let gate: Async.Gate
        func makeAsyncIterator() -> Self { self }
        mutating func next() async -> Int? {
            started.open()
            await Async.Test.cancelled()
            gate.open()
            return nil
        }
    }

    @Test func `a request before the work is seen at once, and only the first request counts`() async throws {
        let shutdown = Async.Shutdown()
        #expect(!shutdown.isRequested)
        #expect(shutdown.request())
        #expect(!shutdown.request())
        #expect(shutdown.isRequested)
        let count = Count()
        try await shutdown.scope {
            #expect(Async.Shutdown.isRequested)
            try await Async.Shutdown.wait()
            await Async.Shutdown.handling {
                #expect(count.now == 1)
            } onRequest: {
                count.add()
            }
        }
        #expect(count.now == 1)
    }

    @Test func `a request during the work ends the wait, runs the handlers in order, and cancels nothing`() async throws {
        let shutdown = Async.Shutdown()
        // SAFETY: the synchronous handlers append to one array, which an atomic cannot hold.
        let order = Mutex<[Int]>([])
        try await shutdown.scope {
            #expect(!Async.Shutdown.isRequested)
            let waited = Task.immediate { try await Async.Shutdown.wait() }
            let isFirst = await Async.Shutdown.handling {
                await Async.Shutdown.handling {
                    shutdown.request()
                } onRequest: {
                    order.withLock { $0.append(2) }
                }
            } onRequest: {
                order.withLock { $0.append(1) }
            }
            #expect(isFirst)
            try await waited.value
            #expect(Async.Shutdown.isRequested)
            #expect(!Task.isCancelled)
        }
        #expect(order.withLock { $0 } == [1, 2])
    }

    @Test func `a request after the work runs no handler`() async {
        let shutdown = Async.Shutdown()
        let count = Count()
        await shutdown.scope {
            await Async.Shutdown.handling {
            } onRequest: {
                count.add()
            }
        }
        shutdown.request()
        #expect(count.now == 0)
    }

    @Test func `a scope gives the value and the typed error of its work`() async {
        let shutdown = Async.Shutdown()
        #expect(await shutdown.scope { 7 } == 7)
        await #expect(throws: Failure.stated) {
            try await shutdown.scope { () async throws(Failure) in throw Failure.stated }
        }
        await #expect(throws: Failure.stated) {
            try await shutdown.scope { () async throws(Failure) in
                try await Async.Shutdown.cancelling { () async throws(Failure) in throw Failure.stated }
            }
        }
    }

    @Test func `shielded work sees no request of the scopes around it, and one of a scope inside it`() async throws {
        let outer = Async.Shutdown()
        try await outer.scope {
            outer.request()
            try await Async.Shutdown.shielding {
                #expect(!Async.Shutdown.isRequested)
                let inner = Async.Shutdown()
                try await inner.scope {
                    async let isSeen = Async.Shutdown.isRequested
                    #expect(await !isSeen)
                    inner.request()
                    try await Async.Shutdown.wait()
                }
            }
            #expect(Async.Shutdown.isRequested)
        }
        await #expect(throws: Failure.stated) {
            try await Async.Shutdown.shielding { () async throws(Failure) in throw Failure.stated }
        }
    }

    @Test func `a request to the outer scope reaches the inner one, and one to the inner scope stays there`() async throws {
        let outer = Async.Shutdown()
        let inner = Async.Shutdown()
        try await outer.scope {
            try await inner.scope {
                inner.request()
                try await Async.Shutdown.wait()
                #expect(Async.Shutdown.isRequested)
            }
            #expect(!Async.Shutdown.isRequested)
            let second = Async.Shutdown()
            try await second.scope {
                #expect(!Async.Shutdown.isRequested)
                outer.request()
                try await Async.Shutdown.wait()
                #expect(Async.Shutdown.isRequested)
            }
            #expect(!second.isRequested)
            await Async.Shutdown().scope { #expect(Async.Shutdown.isRequested) }
        }
    }

    @Test func `child tasks, task groups and a task that outlives the scope see the request, and a detached task does not`() async throws {
        let outer = Async.Shutdown()
        let left = await outer.scope {
            await Async.Shutdown().scope {
                Task { try await Async.Shutdown.wait() }
            }
        }
        try await outer.scope {
            async let child: Void = Async.Shutdown.wait()
            try await withThrowingTaskGroup(of: Void.self) { group in
                for _ in 0..<10 {
                    group.addTask { try await Async.Shutdown.wait() }
                }
                outer.request()
                try await group.waitForAll()
            }
            try await child
            #expect(await Task.detached { Async.Shutdown.isRequested }.value == false)
        }
        try await left.value
    }

    @Test func `a handler runs at most once, and exactly once where the request came before the end`() async {
        for round in 0..<2_000 {
            let shutdown = Async.Shutdown()
            let count = Count()
            let requested = await shutdown.scope {
                await withTaskGroup(of: Void.self) { group in
                    let during = AsyncStream.makeStream(of: Never.self)
                    for number in 0..<2 {
                        group.addTask {
                            shutdown.request()
                            if number < round % 3 { during.continuation.finish() }
                        }
                    }
                    let requested = await Async.Shutdown.handling {
                        if round % 3 > 0 { for await _ in during.stream {} }
                        return Async.Shutdown.isRequested
                    } onRequest: {
                        count.add()
                    }
                    await group.waitForAll()
                    return requested
                }
            }
            #expect(count.now <= 1)
            if requested { #expect(count.now == 1) }
        }
    }

    @Test func `cancellation ends a wait with an error, and a request made first wins over it`() async {
        for round in 0..<1_000 {
            let shutdown = Async.Shutdown()
            let wait = { @Sendable () async -> Bool in
                await shutdown.scope {
                    do throws(CancellationError) {
                        try await Async.Shutdown.wait()
                        return true
                    } catch {
                        return false
                    }
                }
            }
            let task = round.isMultiple(of: 2) ? Task.immediate { await wait() } : Task { await wait() }
            switch round % 3 {
            case 0:
                task.cancel()
                #expect(await task.value == false)
                #expect(!shutdown.isRequested)

            case 1:
                shutdown.request()
                task.cancel()
                #expect(await task.value)

            default:
                await withTaskGroup(of: Void.self) { group in
                    group.addTask { shutdown.request() }
                    group.addTask { task.cancel() }
                }
                _ = await task.value
            }
        }
    }

    @Test func `outside any scope nothing is requested, no handler runs and a wait ends by cancellation only`() async {
        #expect(!Async.Shutdown.isRequested)
        let count = Count()
        #expect(
            await Async.Shutdown.handling {
                3
            } onRequest: {
                count.add()
            } == 3
        )
        #expect(await Async.Shutdown.cancelling { Task.isCancelled } == false)
        #expect(count.now == 0)
        let task = Task.immediate { try await Async.Shutdown.wait() }
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
        var seen: [Int] = []
        let base = AsyncStream<Int> { continuation in
            for number in 1...3 { continuation.yield(number) }
            continuation.finish()
        }
        for await number in Async.Shutdown.Sequence(base) { seen.append(number) }
        #expect(seen == [1, 2, 3])
    }

    @Test func `a request cancels only the work inside cancelling, and so does a cancellation from outside`() async {
        let shutdown = Async.Shutdown()
        await shutdown.scope {
            let sleeping = Task.immediate {
                await Async.Shutdown.cancelling {
                    await Async.Test.cancelled()
                    return Task.isCancelled
                }
            }
            shutdown.request()
            #expect(await sleeping.value)
            #expect(!Task.isCancelled)
            let isCancelled = await Async.Shutdown.cancelling {
                await Async.Test.cancelled()
                return Task.isCancelled
            }
            #expect(isCancelled)
        }
        let task = Task {
            await Async.Shutdown.cancelling {
                await Async.Test.cancelled()
                return Task.isCancelled
            }
        }
        task.cancel()
        #expect(await task.value)
    }

    @Test func `a sequence ends at the request, while it waits and between two elements`() async throws {
        let shutdown = Async.Shutdown()
        await shutdown.scope {
            let (stream, continuation) = AsyncStream.makeStream(of: Int.self)
            for number in 1...3 { continuation.yield(number) }
            var iterator = Async.Shutdown.Sequence(stream).makeAsyncIterator()
            #expect(await iterator.next() == 1)
            #expect(await iterator.next() == 2)
            shutdown.request()
            #expect(await iterator.next() == nil)
            #expect(await iterator.next() == nil)
        }
        let second = Async.Shutdown()
        try await second.scope {
            let count = Task.immediate {
                var count = 0
                for try await _ in Async.Shutdown.Sequence(Waiting()) { count += 1 }
                return count
            }
            second.request()
            let counted = try await count.value
            #expect(counted == 0)
        }
    }

    @Test func `a sequence ends at the request without waiting for a base that answers late`() async throws {
        let (answers, answer) = AsyncStream.makeStream(of: Int.self)
        let shutdown = Async.Shutdown()
        await shutdown.scope {
            let ended = Task.immediate {
                var iterator = Async.Shutdown.Sequence(Late(answers: answers)).makeAsyncIterator()
                let first = await iterator.next()
                let second = await iterator.next()
                return first == nil && second == nil
            }
            shutdown.request()
            #expect(await ended.value)
        }
        answer.yield(1)
    }

    @Test func `a request cancels the work of the base that the sequence waits on`() async {
        let shutdown = Async.Shutdown()
        let started = Async.Gate()
        let gate = Async.Gate()
        await shutdown.scope {
            async let ended = {
                var iterator = Async.Shutdown.Sequence(Heard(started: started, gate: gate)).makeAsyncIterator()
                return await iterator.next() == nil
            }()
            await started.wait()
            shutdown.request()
            #expect(await ended)
        }
        await gate.wait()
    }

    @Test func `a scope that ended leaves nothing in the shutdown it followed`() async {
        let shutdown = Async.Shutdown()
        await shutdown.scope {
            #expect(shutdown.state.withLock { $0.handlers.count } == 1)
        }
        #expect(shutdown.state.withLock { $0.handlers.isEmpty })
    }

    @Test func `an operation that ends while its handler runs returns after the handler`() async {
        for _ in 0..<20 {
            let shutdown = Async.Shutdown()
            let count = Count()
            let isRunning = Async.Gate()
            await shutdown.scope {
                let request = Task.detached { shutdown.request() }
                await Async.Shutdown.handling {
                    await isRunning.wait()
                } onRequest: {
                    isRunning.open()
                    for _ in 0..<100_000 where count.now > 0 {}
                    count.add()
                }
                #expect(count.now == 1)
                #expect(await request.value)
            }
        }
    }

    @Test func `a sequence passes on the failure of its base, and a cancellation that is not the request's`() async {
        await Async.Shutdown().scope {
            await #expect(throws: Failure.stated) {
                for try await _ in Async.Shutdown.Sequence(Failing()) {}
            }
            let task = Task {
                for try await _ in Async.Shutdown.Sequence(Waiting()) {}
            }
            task.cancel()
            await #expect(throws: CancellationError.self) { try await task.value }
        }
    }

    @Test func `an ended scope and an ended wait leave nothing behind in the shutdown`() async {
        let shutdown = Async.Shutdown()
        for _ in 0..<100 {
            await shutdown.scope {
                await Async.Shutdown.handling {
                } onRequest: {
                }
                let task = Task { try await Async.Shutdown.wait() }
                task.cancel()
                _ = await task.result
            }
        }
        weak var counted: Count?
        await shutdown.scope {
            let count = Count()
            counted = count
            await Async.Shutdown.handling {
            } onRequest: {
                count.add()
            }
            #expect(!Async.Shutdown.isRequested)
        }
        #expect(counted == nil)
        weak var held: Async.Shutdown?
        do {
            let ended = Async.Shutdown()
            held = ended
            await shutdown.scope { await ended.scope {} }
        }
        #expect(held == nil)
        #expect(shutdown.request())
    }

    final class Held: Sendable {
        let released: Async.Gate
        init(released: Async.Gate = Async.Gate()) { self.released = released }
        deinit { released.open() }
    }

    struct Reading: AsyncSequence, AsyncIteratorProtocol {
        let held: Held
        var number = 0
        func makeAsyncIterator() -> Self { self }
        mutating func next() async -> Int? {
            number += 1
            return number
        }
    }

    @Test func `a sequence registers once for all its elements, and a dropped iterator leaves nothing`() async throws {
        let shutdown = Async.Shutdown()
        let released = Async.Gate()
        await shutdown.scope {
            do {
                var iterator = Async.Shutdown.Sequence(Reading(held: Held(released: released))).makeAsyncIterator()
                for number in 1...5 {
                    #expect(await iterator.next() == number)
                    #expect(Async.Shutdown.current?.state.withLock { $0.handlers.count } == 1)
                }
            }
            #expect(Async.Shutdown.current?.state.withLock { $0.handlers.isEmpty } == true)
        }
        await released.wait()
    }

    struct Cancellation: AsyncSequence, AsyncIteratorProtocol {
        func makeAsyncIterator() -> Self { self }
        mutating func next() async -> Bool? { Task.isCancelled }
    }

    @Test func `a sequence follows the scope that asks for each element`() async {
        let first = Async.Shutdown()
        let second = Async.Shutdown()
        var iterator = Async.Shutdown.Sequence(Reading(held: Held())).makeAsyncIterator()
        #expect(await first.scope { await iterator.next(isolation: #isolation) } == 1)
        #expect(await second.scope { await iterator.next(isolation: #isolation) } == 2)
        #expect(first.state.withLock { $0.handlers.isEmpty })
        second.request()
        #expect(await second.scope { await iterator.next(isolation: #isolation) } == nil)
    }

    @MainActor
    final class Reader {
        var iterator = Async.Shutdown.Sequence(Cancellation()).makeAsyncIterator()

        func next() async -> Bool? {
            var held = iterator
            let answer = await held.next(isolation: #isolation)
            iterator = held
            return answer
        }
    }

    @MainActor
    @Test func `a cancelled reader cancels the base, and the next reader does not inherit it`() async {
        await Async.Shutdown().scope {
            let reader = Reader()
            #expect(await reader.next() == false)
            let cancelled = Task {
                unsafe withUnsafeCurrentTask { unsafe $0?.cancel() }
                return await reader.next()
            }
            #expect(await cancelled.value == true)
            #expect(await reader.next() == false)
        }
    }
}
