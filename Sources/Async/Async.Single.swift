import Synchronization
public import _Concurrency

extension Async {

    public final class Single: Sendable {

        let running = Atomic<Bool>(false)

        public init() {}
    }
}

extension Async.Single {

    public var busy: Bool { running.load(ordering: .acquiring) }

    @discardableResult
    public func begin(_ work: @escaping @Sendable () async -> Void) -> Task<Void, Never>? {
        guard running.compareExchange(expected: false, desired: true, ordering: .acquiringAndReleasing).exchanged else {
            return nil
        }
        return Task {
            await work()
            running.store(false, ordering: .releasing)
        }
    }
}
