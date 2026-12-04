extension Async.Precedence {

    /// The conditions that hold when an operation completes, which `resolve(_:success:onShutdown:onCancelled:onTimeout:)` ranks.
    @frozen
    public struct Condition: OptionSet, Sendable, Hashable {
        public let rawValue: UInt8

        @inlinable
        public init(rawValue: UInt8) {
            self.rawValue = rawValue
        }
    }
}

extension Async.Precedence.Condition {
    /// The owner of the operation was shut down.
    public static let shutDown = Self(rawValue: 1 << 0)

    /// The waiting task was cancelled.
    public static let cancelled = Self(rawValue: 1 << 1)

    /// The deadline of the operation passed.
    public static let timedOut = Self(rawValue: 1 << 2)
}
