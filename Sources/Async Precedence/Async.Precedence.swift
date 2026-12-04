extension Async {

    public enum Precedence {}
}

extension Async.Precedence {

    @inlinable
    public static func resolve<Outcome>(
        // swift-linter:disable:next bool public parameter
        // REASON: the three conditions are seen independently and can hold at once; this function exists to rank them, so each stays a flag.
        shutdown: Bool,
        // swift-linter:disable:next bool public parameter
        // REASON: the three conditions are seen independently and can hold at once; this function exists to rank them, so each stays a flag.
        cancelled: Bool,
        // swift-linter:disable:next bool public parameter
        // REASON: the three conditions are seen independently and can hold at once; this function exists to rank them, so each stays a flag.
        timedOut: Bool,
        success: @autoclosure () -> Outcome,
        onShutdown: @autoclosure () -> Outcome,
        onCancelled: @autoclosure () -> Outcome,
        onTimeout: @autoclosure () -> Outcome
    ) -> Outcome {
        if shutdown { return onShutdown() }
        if cancelled { return onCancelled() }
        if timedOut { return onTimeout() }
        return success()
    }

}
