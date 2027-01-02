import Async
import Async_Fanout
import Async_Test_Support
import Standard_Library_Extensions_Test_Support
import Synchronization
import Testing

enum `Async.Fanout Tests` {}

extension `Async.Fanout Tests` {
    @Suite
    struct `Async fanout bounds concurrent work and preserves result order` {
    }
}

extension `Async.Fanout Tests`.`Async fanout bounds concurrent work and preserves result order` {
    @Suite struct `Fanout operations preserve their basic behavior` {}

    @Suite struct `Fanout operations preserve boundary behavior` {}

    @Suite struct `Fanout operations compose with their dependencies` {}
}

extension `Async.Fanout Tests`.`Async fanout bounds concurrent work and preserves result order`.`Fanout operations preserve their basic behavior` {

    @Test(.hang)
    func `Results come back in input order however the work completes`() async {
        let items = Array(0..<24)
        let turns = (0...24).map { _ in AsyncStream.makeStream(of: Never.self) }
        turns[24].continuation.finish()

        let results = await Async.Fanout(jobs: 24).map(items) { item in

            for await _ in turns[item + 1].stream {}
            turns[item].continuation.finish()
            return item
        }

        #expect(results == items)
    }

    @Test(.hang)
    func `Work that does not suspend and work that does give the same results`() async {
        let fanout = Async.Fanout(jobs: 2)
        let direct = await fanout.map([1, 2, 3]) { (item: Int) -> Int in item * 2 }
        let suspending = await fanout.map([1, 2, 3]) { (item: Int) async -> Int in
            await Task { item * 2 }.value
        }
        #expect(direct == [2, 4, 6])
        #expect(suspending == direct)
    }

    @Test(.hang)
    func `Every item is measured, and none twice, when the bound is below the population`() async {
        let items = Array(0..<200)

        let results = await Async.Fanout(jobs: 4).map(items) { $0 * 2 }

        #expect(results == items.map { $0 * 2 })
    }

    @Test(.hang)
    func `Completion is reported once per item, counting up to the population`() async {
        let counts = Counts()

        _ = await Async.Fanout(jobs: 6).map(Array(0..<50)) {
            $0
        } completed: {
            counts.record($0)
        }

        #expect(counts.observed == Array(1...50))
    }
}

extension `Async.Fanout Tests`.`Async fanout bounds concurrent work and preserves result order`.`Fanout operations preserve boundary behavior` {

    @Test(.hang)
    func `An empty population runs nothing and reports nothing`() async {
        let counts = Counts()

        let results = await Async.Fanout(jobs: 4).map([Swift::Int]()) {
            $0
        } completed: {
            counts.record($0)
        }

        #expect(results.isEmpty)
        #expect(counts.observed.isEmpty)
    }

    @Test(.hang)
    func `An empty population of work that waits runs nothing`() async {
        let work: @Sendable (Swift::Int) async -> Swift::Int = { $0 }
        #expect(await Async.Fanout(jobs: 4).map([Swift::Int](), work).isEmpty)
    }

    @Test(.hang)
    func `Work that waits reports each item it completed`() async {
        let counts = Counts()
        let work: @Sendable (Swift::Int) async -> Swift::Int = { $0 * 2 }
        #expect(await Async.Fanout(jobs: 2).map([1, 2, 3], work) { counts.record($0) } == [2, 4, 6])
        #expect(counts.observed == [1, 2, 3])
    }

    @Test
    func `The bound is at least one, whatever it is asked for`() {
        #expect(Async.Fanout(jobs: 0).jobs == 1)
        #expect(Async.Fanout(jobs: Cardinal(UInt(clamping: -8))).jobs == 1)
        #expect(Async.Fanout(jobs: 3).jobs == 3)
    }
}

private final class Counts: Sendable {
    // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await; no atomic holds a collection.
    private let storage = Mutex([Swift::Int]())
}

extension Counts {
    func record(_ count: Swift::Int) {
        storage.withLock { $0.append(count) }
    }

    var observed: [Swift::Int] {
        storage.withLock { $0 }
    }
}
