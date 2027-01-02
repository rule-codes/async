import _Concurrency

extension Async {

    public struct Fanout: Sendable {

        public let jobs: Cardinal

        public init(jobs: Cardinal) {
            self.jobs = Swift::max(.one, jobs)
        }
    }
}

extension Async.Fanout {

    public func map<Item: Sendable, Result: Sendable>(
        _ items: [Item],
        _ work: @escaping @Sendable (Item) -> Result,
        completed: @escaping @Sendable (Swift::Int) -> Void = { _ in }
    ) async -> [Result] {
        guard !items.isEmpty else { return [] }
        return await withTaskGroup(of: (offset: Swift::Int, value: Result).self) { group in
            var next = 0
            var finished = 0
            var results = [Result?](repeating: nil, count: items.count)

            while next < items.count, next < Swift::Int(clamping: jobs) {
                let offset = next
                let item = items[offset]
                group.addTask { (offset: offset, value: work(item)) }
                next += 1
            }
            while let outcome = await group.next() {
                results[outcome.offset] = outcome.value
                finished += 1
                completed(finished)
                guard next < items.count else { continue }
                let offset = next
                let item = items[offset]
                group.addTask { (offset: offset, value: work(item)) }
                next += 1
            }
            var values: [Result] = []
            values.reserveCapacity(items.count)
            for case let value? in results { values.append(value) }
            return values
        }
    }
}

extension Async.Fanout {

    public func map<Item: Sendable, Result: Sendable>(
        _ items: [Item],
        _ work: @escaping @Sendable (Item) async -> Result,
        completed: @escaping @Sendable (Swift::Int) -> Void = { _ in }
    ) async -> [Result] {
        guard !items.isEmpty else { return [] }
        return await withTaskGroup(of: (offset: Swift::Int, value: Result).self) { group in
            var next = 0
            var finished = 0
            var results = [Result?](repeating: nil, count: items.count)

            while next < items.count, next < Swift::Int(clamping: jobs) {
                let offset = next
                let item = items[offset]
                group.addTask { (offset: offset, value: await work(item)) }
                next += 1
            }
            while let outcome = await group.next() {
                results[outcome.offset] = outcome.value
                finished += 1
                completed(finished)
                guard next < items.count else { continue }
                let offset = next
                let item = items[offset]
                group.addTask { (offset: offset, value: await work(item)) }
                next += 1
            }
            var values: [Result] = []
            values.reserveCapacity(items.count)
            for case let value? in results { values.append(value) }
            return values
        }
    }
}

extension Async.Fanout: Swift.Equatable {}
extension Async.Fanout: Swift.Hashable {}
