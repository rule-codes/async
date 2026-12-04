#if Clock
    public import Async
    internal import Ownership

    extension Async.Stream {
        public struct Distinct: Sendable {
            @usableFromInline
            let base: Async.Stream<Element>

            @usableFromInline
            init(base: Async.Stream<Element>) {
                self.base = base
            }
        }
    }

    extension Async.Stream.Distinct where Element: Equatable {
        public func consecutive() -> Async.Stream<Element> {
            consecutive { $0 == $1 }
        }
    }

    extension Async.Stream.Distinct {
        public func consecutive(
            _ areEqual: @escaping @Sendable (Element, Element) -> Bool
        ) -> Async.Stream<Element> {

            Async.Stream<Element> { [base] in
                let state = Async.Stream<Element>.Distinct.State(stream: base, areEqual: areEqual)
                return Async.Stream<Element>.Iterator {
                    await state.next()
                }
            }

        }

        public func consecutive<Key: Equatable & Sendable>(
            by key: @escaping @Sendable (Element) -> Key
        ) -> Async.Stream<Element> {

            consecutive { key($0) == key($1) }

        }
    }

    extension Async.Stream.Distinct where Element: Equatable {
        @available(*, deprecated, renamed: "consecutive()")
        public func untilChanged() -> Async.Stream<Element> {
            consecutive()
        }
    }

    extension Async.Stream.Distinct {
        @available(*, deprecated, renamed: "consecutive(_:)")
        public func untilChanged(
            _ areEqual: @escaping @Sendable (Element, Element) -> Bool
        ) -> Async.Stream<Element> {
            consecutive(areEqual)
        }

        @available(*, deprecated, renamed: "consecutive(by:)")
        public func untilChanged<Key: Equatable & Sendable>(
            by key: @escaping @Sendable (Element) -> Key
        ) -> Async.Stream<Element> {
            consecutive(by: key)
        }
    }

#endif
