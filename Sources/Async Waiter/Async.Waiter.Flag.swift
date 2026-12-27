#if Waiter
    public import Synchronization

    extension Async.Waiter {

        public final class Flag: Sendable {
            @usableFromInline
            let _bits: Atomic<UInt8>

            public init() {
                self._bits = Atomic(0)
            }
        }
    }

    extension Async.Waiter.Flag {
        @usableFromInline
        static let cancelledBit: UInt8 = 1

        @usableFromInline
        static let timedOutBit: UInt8 = 2

        public var cancelled: Bool {
            _bits.load(ordering: .relaxed) & Self.cancelledBit != 0
        }

        public var timedOut: Bool {
            _bits.load(ordering: .relaxed) & Self.timedOutBit != 0
        }

        public var isFlagged: Bool {
            _bits.load(ordering: .relaxed) != 0
        }

        @discardableResult
        public func cancel() -> Bool {
            setFlag(Self.cancelledBit)
        }

        @discardableResult
        public func timeout() -> Bool {
            setFlag(Self.timedOutBit)
        }

        private func setFlag(_ mask: UInt8) -> Bool {
            _bits.bitwiseOr(mask, ordering: .relaxed).oldValue & mask == 0
        }
    }
#endif
