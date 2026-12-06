#if Clock
    public import Async
    public import Clock_Concurrency

    extension Async.Stream {

        public struct Buffer: Sendable {
            @usableFromInline
            let base: Async.Stream<Element>

            @usableFromInline
            init(base: Async.Stream<Element>) {
                self.base = base
            }
        }
    }

    extension Async.Stream {

        public var buffer: Buffer { Buffer(base: self) }
    }

    extension Async.Stream.Buffer {

        public func count(_ count: Cardinal) -> Async.Stream<[Element]> {
            Async.Stream<[Element]> { [base] in
                let state = Async.Stream<Element>.Buffer.Count.State(stream: base, count: Int(clamping: count))
                return Async.Stream<[Element]>.Iterator {
                    await state.next()
                }
            }
        }
    }

    extension Async.Stream.Buffer {

        public func time(
            _ duration: Swift.Duration,
            clock: some Clock.Nonsending<Swift.Duration> = Swift::ContinuousClock()
        ) -> Async.Stream<[Element]> {
            Async.Stream<[Element]> { [base] in
                let state = Async.Stream<Element>.Buffer.Time.State(
                    stream: base,
                    duration: duration,
                    clock: Clock.`Any`(clock)
                )
                return Async.Stream<[Element]>.Iterator {
                    await state.next()
                }
            }
        }
    }

    extension Async.Stream.Buffer {

        public func window(
            count: Cardinal,
            time duration: Swift.Duration,
            clock: some Clock.Nonsending<Swift.Duration> = Swift::ContinuousClock()
        ) -> Async.Stream<[Element]> {
            Async.Stream<[Element]> { [base] in
                let state = Async.Stream<Element>.Buffer.Window.State(
                    stream: base,
                    count: Int(clamping: count),
                    duration: duration,
                    clock: Clock.`Any`(clock)
                )
                return Async.Stream<[Element]>.Iterator {
                    await state.next()
                }
            }
        }
    }
#endif
