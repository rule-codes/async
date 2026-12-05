#if Clock
    public import Async

    extension Async.Stream {

        public struct Drop: Sendable {
            @usableFromInline
            let base: Async.Stream<Element>

            @usableFromInline
            init(base: Async.Stream<Element>) {
                self.base = base
            }
        }
    }

    extension Async.Stream {

        public var drop: Drop { Drop(base: self) }
    }

    extension Async.Stream.Drop {

        @_disfavoredOverload
        @available(*, deprecated, message: "rewrite: callAsFunction(Cardinal(UInt(clamping: $0)))")
        public func callAsFunction(_ count: some BinaryInteger) -> Async.Stream<Element> {
            self(Cardinal(UInt(clamping: count)))
        }

        public func callAsFunction(_ count: Cardinal) -> Async.Stream<Element> {
            Async.Stream<Element> { [base] in
                let state = Async.Stream<Element>.Drop.Count(stream: base, count: Int(clamping: count))
                return Async.Stream<Element>.Iterator {
                    await state.next()
                }
            }
        }

        public func `while`(
            _ predicate: @escaping @Sendable (Element) -> Bool
        ) -> Async.Stream<Element> {
            Async.Stream<Element> { [base] in
                let state = Async.Stream<Element>.Drop.While(stream: base, predicate: predicate)
                return Async.Stream<Element>.Iterator {
                    await state.next()
                }
            }
        }
    }
#endif
