extension Async {
    package enum Test {}
}

extension Async.Test {
    @discardableResult
    package static func settle(
        attempts: Int = 1_000_000,
        until condition: () async -> Bool
    ) async -> Bool {
        var remaining = attempts
        while remaining > 0 {
            if await condition() { return true }
            remaining -= 1
            // swift-linter:disable:next task sleep
            // REASON: the primitive under test has no event to await for this state, so the check runs again after the other tasks have had a turn.
            await Task.yield()
        }
        return await condition()
    }

    package static func interleave(_ times: Int = 1) async {
        var remaining = times
        while remaining > 0 {
            remaining -= 1
            // swift-linter:disable:next task sleep
            // REASON: a load test varies the order in which tasks run; it waits for no work to finish.
            await Task.yield()
        }
    }
}
