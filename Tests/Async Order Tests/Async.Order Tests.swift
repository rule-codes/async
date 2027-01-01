import Async
import Async_Promise
import Standard_Library_Extensions_Test_Support
import Synchronization
import Testing

@testable import Async_Order

@Suite(.hang)
struct `Async.Order Tests` {
    actor Log {
        var started: [Int] = []
        var ended: [Int] = []
        var now = 0
        var most = 0

        func start(_ number: Int) {
            started.append(number)
            now += 1
            most = max(most, now)
        }

        func end(_ number: Int) {
            ended.append(number)
            now -= 1
        }
    }

    actor Store {
        let order = Async.Order()
        var started: [Int] = []

        nonisolated func record(_ number: Int, priority: TaskPriority) {
            order.add(priority: priority, on: self) { store in
                store.started.append(number)
                await `Async.Order Tests`.jitter(number)
            }
        }
    }

    enum Failure: Swift::Error {
        case refused
    }

    @TaskLocal static var tag = 0

    @MainActor static var seen: [Int] = []

    static func jitter(_ number: Int) async {
        for _ in 0..<(number * 7 % 5) {
            await Task {}.value
        }
    }

    static func load() -> [Task<Void, Never>] {
        (0..<64).map { number in
            Task(priority: number.isMultiple(of: 2) ? .high : .low) {
                while !Task.isCancelled {
                    await Task {}.value
                }
            }
        }
    }

    static func escalation(
        _ reached: Async.Gate,
        _ raised: Async.Promise<TaskPriority>
    ) async {
        await withTaskPriorityEscalationHandler {
            reached.open()
            _ = await raised.value()
        } onPriorityEscalated: { _, priority in
            raised.fulfill(priority)
        }
    }

    @Test(arguments: 0..<5)
    func `under load each work starts after the one before it has ended`(round: Int) async {
        let load = Self.load()
        let order = Async.Order()
        let log = Log()
        for number in 0..<500 {
            order.add(priority: [.low, .medium, .high][(number + round) % 3]) {
                await log.start(number)
                await Self.jitter(number)
                await log.end(number)
            }
        }
        await order.add {}.value
        for task in load { task.cancel() }
        #expect(await log.started == Array(0..<500))
        #expect(await log.ended == Array(0..<500))
        #expect(await log.most == 1)
    }

    @Test(arguments: 0..<5)
    func `under load work added onto an actor starts in the order added`(round: Int) async {
        let load = Self.load()
        let store = Store()
        for number in 0..<500 {
            store.record(number, priority: [.low, .medium, .high][(number + round) % 3])
        }
        await store.order.add(on: store) { _ in }.value
        for task in load { task.cancel() }
        #expect(await store.started == Array(0..<500))
    }

    @Test
    func `adders running at the same time each keep their own order`() async {
        let order = Async.Order()
        let log = Log()
        await withTaskGroup(of: Void.self) { group in
            for adder in 0..<8 {
                group.addTask {
                    for number in 0..<100 {
                        order.add { await log.start(adder * 1000 + number) }
                    }
                }
            }
        }
        await order.add {}.value
        let started = await log.started
        #expect(started.count == 800)
        for adder in 0..<8 {
            #expect(started.filter { $0 / 1000 == adder } == (0..<100).map { adder * 1000 + $0 })
        }
    }

    @Test
    func `while work on an actor is suspended the next work starts`() async {
        let order = Async.Order()
        let store = Store()
        let gate = Async.Gate()
        let first = order.add(on: store) { _ in await gate.wait() }
        order.add { gate.open() }
        await first.value
    }

    @Test
    func `while work added without an actor is suspended the next work has not started`() async {
        let order = Async.Order()
        let log = Log()
        let held = Async.Gate()
        let reached = Async.Gate()
        order.add {
            reached.open()
            await held.wait()
            await log.end(1)
        }
        let second = order.add { await log.start(2) }
        await reached.wait()
        #expect(await log.started.isEmpty)
        held.open()
        await second.value
        #expect(await log.ended == [1])
        #expect(await log.started == [2])
    }

    @Test
    func `work on an actor may await work it adds after itself`() async {
        let order = Async.Order()
        let store = Store()
        let value = await order.add(on: store) { store in
            await order.add(on: store) { _ in 7 }.value
        }.value
        #expect(value == 7)
    }

    @Test
    func `work added onto the main actor runs there and starts in the order added`() async {
        let order = Async.Order()
        for number in 0..<100 {
            order.add(on: .shared) { Self.seen.append(number) }
        }
        await order.add(on: .shared) {}.value
        #expect(await Self.seen == Array(0..<100))
    }

    @Test
    func `the task gives the value or the failure of its work`() async {
        let order = Async.Order()
        let store = Store()
        let fails: @Sendable () async throws -> Int = { throw Failure.refused }
        let first = order.add(fails)
        let second = order.add { 2 }
        let third = order.add(on: store) { _ throws -> Int in throw Failure.refused }
        let fourth = order.add(on: .shared) { () throws -> Int in throw Failure.refused }
        await #expect(throws: Failure.self) { try await first.value }
        #expect(await second.value == 2)
        await #expect(throws: Failure.self) { try await third.value }
        let fifth = order.add(holding: .shared) { () throws -> Int in throw Failure.refused }
        await #expect(throws: Failure.self) { try await fourth.value }
        await #expect(throws: Failure.self) { try await fifth.value }
        let sixth = Async.Order().add(on: .shared) { () throws -> Int in throw Failure.refused }
        let seventh = Async.Order().add(holding: .shared) { () throws -> Int in throw Failure.refused }
        await #expect(throws: Failure.self) { try await sixth.value }
        await #expect(throws: Failure.self) { try await seventh.value }
    }

    @Test
    func `throwing work that holds the order waits for the work before it`() async throws {
        let order = Async.Order()
        let log = Log()
        let held = Async.Gate()
        order.add {
            await held.wait()
            await log.end(1)
        }
        let second = order.add(holding: .shared) { () throws -> [Int] in await log.ended }
        held.open()
        #expect(try await second.value == [1])
    }

    @Test
    func `cancel reaches every unfinished work, which keeps its place, and no later one`() async {
        let order = Async.Order()
        let store = Store()
        let held = Async.Gate()
        let first = order.add {
            await held.wait()
            return Task.isCancelled
        }
        let second = order.add(on: store) { store in
            store.started.append(2)
            return Task.isCancelled
        }
        order.cancel()
        let third = order.add {
            let started = await store.started
            return (started: started, isCancelled: Task.isCancelled)
        }
        held.open()
        #expect(await first.value)
        #expect(await second.value)
        let last = await third.value
        #expect(last.started == [2])
        #expect(!last.isCancelled)
    }

    @Test
    func `cancelling one task leaves it in its place and the others untouched`() async {
        let order = Async.Order()
        let held = Async.Gate()
        let first = order.add {
            await held.wait()
            return Task.isCancelled
        }
        let second = order.add { Task.isCancelled }
        second.cancel()
        held.open()
        #expect(await !first.value)
        #expect(await second.value)
    }

    @Test
    func `the order is idle once every added work has ended`() async {
        let order = Async.Order()
        let held = Async.Gate()
        #expect(order.isIdle)
        let first = order.add { await held.wait() }
        let second = order.add {}
        #expect(!order.isIdle)
        held.open()
        await first.value
        await second.value
        #expect(order.isIdle)
    }

    @Test
    func `work runs with the task locals and the name it was added with`() async {
        let order = Async.Order()
        let task = Self.$tag.withValue(4) {
            order.add(name: "save") { (Self.tag, Task.name) }
        }
        let (tag, name) = await task.value
        #expect(tag == 4)
        #expect(name == "save")
    }

    @Test
    func `higher priority work that waits raises the work before it`() async {
        let order = Async.Order()
        let reached = Async.Gate()
        let raised = Async.Promise<TaskPriority>()
        order.add(priority: .low) { await Self.escalation(reached, raised) }
        await reached.wait()
        order.add(priority: .high) {}
        #expect(await raised.value() == .high)
    }

    @Test
    func `waiting at a higher priority for work to start raises that work`() async {
        let reached = Async.Gate()
        let raised = Async.Promise<TaskPriority>()
        let low = Task(priority: .low) { await Self.escalation(reached, raised) }
        await reached.wait()
        let gate = Async.Gate()
        let wait = Async.Order.started(low, gate)
        let high = Task(priority: .high) { await wait() }
        #expect(await raised.value() == .high)
        gate.open()
        await high.value
    }

    @MainActor
    @Test
    func `with nothing left to wait for, main actor work starts there at once`() async {
        let order = Async.Order()
        // SAFETY: the works and tasks it is shared with append to it synchronously; an actor would add a suspension and change the order under test.
        let log = Mutex([Int]())
        let started = order.add(on: .shared) { log.withLock { $0.append(0) } }
        let after = Task { @MainActor in log.withLock { $0.append(1) } }
        await started.value
        await after.value
        let held = order.add(holding: .shared) { log.withLock { $0.append(2) } }
        let later = Task { @MainActor in log.withLock { $0.append(3) } }
        await held.value
        await later.value
        #expect(log.withLock(\.self) == [0, 1, 2, 3])
    }

    @Test
    func `the first main actor work that may fail gives its value`() async throws {
        let placed = Async.Order().add(on: .shared) { () throws -> Int in 1 }
        let held = Async.Order().add(holding: .shared) { () throws -> Int in 2 }
        #expect(try await placed.value == 1)
        #expect(try await held.value == 2)
    }

    static func isEmpty(_ order: Async.Order) -> Bool {
        order.isIdle && order.state.withLock { $0.newest == nil }
    }

    @Test
    func `an order keeps nothing of work that ended, however it was added`() async throws {
        let order = Async.Order()
        let store = Store()
        await order.add {}.value
        #expect(Self.isEmpty(order))
        try await order.add { () throws in }.value
        #expect(Self.isEmpty(order))
        await order.add(on: store) { _ in }.value
        #expect(Self.isEmpty(order))
        try await order.add(on: store) { _ throws in }.value
        #expect(Self.isEmpty(order))
        await order.add(on: .shared) {}.value
        #expect(Self.isEmpty(order))
        try await order.add(on: .shared) { () throws in }.value
        #expect(Self.isEmpty(order))
        await order.add(holding: .shared) {}.value
        #expect(Self.isEmpty(order))
        try await order.add(holding: .shared) { () throws in }.value
        #expect(Self.isEmpty(order))
    }

    @Test(arguments: 0..<4)
    func `work that may fail waits for the work before it`(kind: Int) async throws {
        let order = Async.Order()
        let store = Store()
        let gate = Async.Gate()
        let ended = Ended()
        order.add {
            await gate.wait()
            ended.flag.store(true, ordering: .releasing)
        }
        let second: Task<Bool, any Swift.Error> =
            switch kind {
            case 0: order.add { () throws -> Bool in ended.flag.load(ordering: .acquiring) }
            case 1: order.add(on: .shared) { () throws -> Bool in ended.flag.load(ordering: .acquiring) }
            case 2: order.add(on: store) { _ throws -> Bool in ended.flag.load(ordering: .acquiring) }
            default: order.add(holding: .shared) { () throws -> Bool in ended.flag.load(ordering: .acquiring) }
            }
        for _ in 0..<50 {
            await Async.Order().add {}.value
            await Async.Order().add(on: .shared) {}.value
            await Async.Order().add(on: store) { _ in }.value
        }
        gate.open()
        #expect(try await second.value)
    }

    @Test
    func `main actor work waits for the work before it`() async {
        let order = Async.Order()
        let gate = Async.Gate()
        let ended = Ended()
        order.add {
            await gate.wait()
            ended.flag.store(true, ordering: .releasing)
        }
        let second = order.add(on: .shared) { ended.flag.load(ordering: .acquiring) }
        for _ in 0..<50 { await Async.Order().add(on: .shared) {}.value }
        gate.open()
        #expect(await second.value)
    }

    final class Ended: Sendable { let flag = Atomic(false) }

    @MainActor
    @Test(arguments: [false, true])
    func `main actor work that waits for its place takes no turn there ahead of other work`(holding: Bool) async {
        let order = Async.Order()
        // SAFETY: the works and tasks it is shared with append to it synchronously; an actor would add a suspension and change the order under test.
        let log = Mutex([Int]())
        for number in 0..<2 {
            if holding {
                order.add(holding: .shared) { log.withLock { $0.append(number) } }
            } else {
                order.add(on: .shared) { log.withLock { $0.append(number) } }
            }
        }
        await Task { @MainActor in log.withLock { $0.append(2) } }.value
        await order.add {}.value
        #expect(log.withLock(\.self) == [0, 2, 1])
    }

    @Test
    func `work that holds the order on the main actor ends before the next work starts`() async {
        let order = Async.Order()
        let log = Log()
        for number in 0..<100 {
            order.add(holding: .shared) {
                await log.start(number)
                await Self.jitter(number)
                await log.end(number)
            }
        }
        await order.add {}.value
        #expect(await log.ended == Array(0..<100))
        #expect(await log.most == 1)
    }
}
