#if !hasFeature(Embedded)
    extension Async.Shutdown {

        public struct Sequence<Base: AsyncSequence> where Base.Element: Sendable {

            let base: Base

            public init(_ base: Base) {
                self.base = base
            }
        }
    }

    extension Async.Shutdown.Sequence: Sendable where Base: Sendable {}

    extension Async.Shutdown.Sequence: AsyncSequence {

        public func makeAsyncIterator() -> Iterator {
            Iterator(base.makeAsyncIterator())
        }
    }
#endif
