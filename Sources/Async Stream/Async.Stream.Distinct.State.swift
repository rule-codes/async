#if Clock
    public import Async
    public import Ownership

    extension Async.Stream.Distinct {
        @usableFromInline
        actor State {
            @usableFromInline
            let box: Async.Stream<Element>.Iterator.Box<Async.Stream<Element>.Iterator>

            @usableFromInline
            let areEqual: @Sendable (Element, Element) -> Bool

            @usableFromInline
            var previous: Element?

            @usableFromInline
            init(
                stream: Async.Stream<Element>,
                areEqual: @escaping @Sendable (Element, Element) -> Bool
            ) {
                self.box = Async.Stream<Element>.Iterator.Box(stream.makeAsyncIterator())
                self.areEqual = areEqual
            }
        }
    }

    extension Async.Stream.Distinct.State {
        @usableFromInline
        func next() async -> Element? {
            while true {
                guard let element = await box.next() else { return nil }

                if let prev = previous, areEqual(prev, element) {

                    continue
                }

                previous = element
                return element
            }
        }
    }

    extension Async.Stream {
        public var distinct: Distinct { Distinct(base: self) }
    }

#endif
