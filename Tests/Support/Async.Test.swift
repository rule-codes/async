extension Async {
    package enum Test {}
}

extension Async.Test {
    package static func interleave(_ times: Int = 1) async {
        var remaining = times
        while remaining > 0 {
            remaining -= 1
            // swift-linter:disable:next task sleep
            // REASON: a load test varies the order in which tasks run; it waits for no work to finish. Job 1755 names `Task.yield()` as the form for a test that needs a suspension point.
            await Task.yield()
        }
    }
}
