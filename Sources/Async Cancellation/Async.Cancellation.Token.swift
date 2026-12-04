extension Async.Cancellation {

    public struct Token: Sendable {
        @usableFromInline
        let source: Async.Cancellation.Source

        @usableFromInline
        init(source: Async.Cancellation.Source) {
            self.source = source
        }
    }
}

extension Async.Cancellation.Token {

    @inlinable
    public var isCancelled: Bool {
        self.source.isCancelled
    }

    @inlinable
    // swift-linter:disable:next compound identifier
    // REASON: the name is the one `Task.checkCancellation()` in the standard library gives this check, so the token reads as the task it stands for.
    public func checkCancellation() throws(Async.Cancellation.Error) {
        if self.source.isCancelled {
            throw .cancelled
        }
    }
}

extension Async.Cancellation.Token {

    @inlinable
    @discardableResult
    // swift-linter:disable:next compound identifier
    // REASON: the name follows the `onCancel:` handler of the standard library's `withTaskCancellationHandler(operation:onCancel:)`, which this registration mirrors.
    public func onCancel(
        _ handler: @escaping @Sendable () -> Void
    ) -> Async.Cancellation.Registration {
        self.source.onCancel(handler)
    }
}
