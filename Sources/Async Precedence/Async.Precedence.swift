extension Async {

    public enum Precedence {}
}

extension Async.Precedence {

    /// Gives the outcome of the condition with the highest rank that holds: shut down, then cancelled, then timed out; else success.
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

    @available(
        *,
        deprecated,
        message: "rewrite: resolve([$0 ? .shutDown : [], $1 ? .cancelled : [], $2 ? .timedOut : []], success: $3, onShutdown: $4, onCancelled: $5, onTimeout: $6)"
    )
    @inlinable
    public static func resolve<Outcome>(
        shutdown: Bool,
        cancelled: Bool,
        timedOut: Bool,
        success: @autoclosure () -> Outcome,
        onShutdown: @autoclosure () -> Outcome,
        onCancelled: @autoclosure () -> Outcome,
        onTimeout: @autoclosure () -> Outcome
    ) -> Outcome {
        resolve(
            [shutdown ? .shutDown : [], cancelled ? .cancelled : [], timedOut ? .timedOut : []],
            success: success(),
            onShutdown: onShutdown(),
            onCancelled: onCancelled(),
            onTimeout: onTimeout()
        )
    }
}
