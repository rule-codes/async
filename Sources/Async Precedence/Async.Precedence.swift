extension Async {

    public enum Precedence {}
}

extension Async.Precedence {

    @inlinable
    public static func resolve<Outcome>(
        _ conditions: Condition,
        success: @autoclosure () -> Outcome,
        onShutdown: @autoclosure () -> Outcome,
        onCancelled: @autoclosure () -> Outcome,
        onTimeout: @autoclosure () -> Outcome
    ) -> Outcome {
        if conditions.contains(.shutDown) { return onShutdown() }
        if conditions.contains(.cancelled) { return onCancelled() }
        if conditions.contains(.timedOut) { return onTimeout() }
        return success()
    }
}
