import _Concurrency

extension Async {

    @discardableResult
    package static func sleep<Clock: _Concurrency::Clock>(
        for duration: Swift::Duration,
        clock: Clock
    ) async -> Bool where Clock.Duration == Swift::Duration {
        let century = Swift::Duration.seconds(3_155_760_000 as Swift::Int64)
        var left = duration
        repeat {
            let step = Swift::max(.zero, Swift::min(left, century))
            do { try await clock.sleep(for: step) } catch { return false }
            left -= step
        } while left > .zero
        return true
    }
}
