extension Async {
    package enum Test {}
}

extension Async.Test {
    package static func cancelled() async {
        let (never, end) = AsyncStream.makeStream(of: Never.self)
        defer { end.finish() }
        for await _ in never {}
    }
}
