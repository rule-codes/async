extension Async.Precedence {

    // UNFROZEN: a set of conditions that gains members.
    public struct Condition: OptionSet, Sendable, Hashable {
        public let rawValue: UInt8

        @inlinable
        public init(rawValue: UInt8) {
            self.rawValue = rawValue
        }
    }
}

extension Async.Precedence.Condition {
    public static let shutDown = Self(rawValue: 1 << 0)

    public static let cancelled = Self(rawValue: 1 << 1)

    public static let timedOut = Self(rawValue: 1 << 2)
}
