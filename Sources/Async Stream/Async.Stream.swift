#if Clock
    internal import Async_Promise
    public import Async
    public import Async_Broadcast
    public import Async_Channel
    public import Clock_Concurrency
    internal import Ownership
    import _Concurrency

    extension Async {
        public struct Stream<Element: Sendable>: AsyncSequence, Sendable {
            @usableFromInline
            let _makeIterator: @Sendable () -> Iterator

            @inlinable
            public init(_ makeIterator: @escaping @Sendable () -> Iterator) {
                self._makeIterator = makeIterator
            }
        }
    }

    extension Async.Stream {
        public typealias AsyncIterator = Iterator
    }

    extension Async.Stream {
        public init<S: AsyncSequence & Sendable>(_ sequence: S) where S.Element == Element {
            self.init {
                let box = Async.Stream<Element>.Iterator.Box(sequence.makeAsyncIterator())
                return Iterator {
                    await box.next()
                }
            }
        }
    }

    extension Async.Stream {
        @inlinable
        public func makeAsyncIterator() -> Iterator {
            _makeIterator()
        }
    }

    extension Async.Stream {
        public static var empty: Self {
            Self { Iterator { nil } }
        }

        public static var never: Self {
            Self {
                Iterator {
                    let cancelled = Async.Promise<Void>()
                    await withTaskCancellationHandler {
                        await cancelled.value()
                    } onCancel: {
                        _ = cancelled.fulfill(())
                    }
                    return nil
                }
            }
        }

        public static func just(_ value: Element) -> Self {
            from([value])
        }

        public static func from<S: Swift::Sequence & Sendable>(_ sequence: S) -> Self
        where S.Element == Element {
            Self {
                let state = State(Array(sequence))
                return Iterator {
                    await state.next()
                }
            }
        }
    }

    extension Async.Stream {

        public func debounce(
            _ duration: Swift.Duration,
            clock: some Clock.Nonsending<Swift.Duration> = Swift::ContinuousClock()
        ) -> Self {
            Self { [self] in
                let state = Async.Stream<Element>.Debounce.State(
                    stream: self,
                    duration: duration,
                    clock: Clock.`Any`(clock)
                )
                return Iterator {
                    await state.next()
                }
            }
        }
    }

    extension Async.Stream {

        public func filter(
            _ predicate: @escaping @Sendable (Element) -> Bool
        ) -> Self {
            Self { [self] in
                let box = Async.Stream<Element>.Iterator.Box(makeAsyncIterator())
                return Iterator {
                    while true {
                        guard let element = await box.next() else { return nil }
                        if predicate(element) {
                            return element
                        }
                    }
                }
            }
        }

        public func filter(
            _ predicate: @escaping @Sendable (Element) async -> Bool
        ) -> Self {
            Self { [self] in
                let box = Async.Stream<Element>.Iterator.Box(makeAsyncIterator())
                return Iterator {
                    while true {
                        guard let element = await box.next() else { return nil }
                        if await predicate(element) {
                            return element
                        }
                    }
                }
            }
        }
    }

    extension Async.Stream {

        public func first() -> Self {
            prefix(1)
        }

        public func first(
            where predicate: @escaping @Sendable (Element) -> Bool
        ) -> Self {
            filter(predicate).first()
        }
    }

    extension Async.Stream {

        public func last() -> Self {
            Self { [self] in
                let state = Async.Stream<Element>.Last.State(stream: self)
                return Iterator {
                    await state.next()
                }
            }
        }

        public func last(
            where predicate: @escaping @Sendable (Element) -> Bool
        ) -> Self {
            filter(predicate).last()
        }
    }

    extension Async.Stream {

        public func reduce<Result: Sendable>(
            _ initial: Result,
            _ accumulator: @escaping @Sendable (Result, Element) -> Result
        ) async -> Result {
            var result = initial
            for await element in self {
                result = accumulator(result, element)
            }
            return result
        }
    }

    extension Async.Stream {

        public static func repeating(_ value: Element, count: Cardinal? = nil) -> Self {
            Self {
                let state = Async.Stream<Element>.Repeat.State(value: value, count: count.map { Int(clamping: $0) })
                return Iterator {
                    await state.next()
                }
            }
        }

        @_disfavoredOverload
        @available(*, deprecated, message: "rewrite: repeating($0, count: Cardinal(UInt(clamping: $1)))")
        public static func repeating(_ value: Element, count: (some BinaryInteger)?) -> Self {
            repeating(value, count: count.map { Cardinal(UInt(clamping: $0)) })
        }
    }

    extension Async.Stream {

        public static func repeating(
            _ value: Element,
            every interval: Swift.Duration,
            count: Cardinal? = nil,
            clock: some Clock.Nonsending<Swift.Duration> = Swift::ContinuousClock()
        ) -> Self {
            Self {
                let state = Async.Stream<Element>.Repeat.Interval.State(
                    value: value,
                    interval: interval,
                    count: count.map { Int(clamping: $0) },
                    clock: Clock.`Any`(clock)
                )
                return Iterator {
                    await state.next()
                }
            }
        }

        @_disfavoredOverload
        @available(*, deprecated, message: "rewrite: repeating($0, every: $1, count: Cardinal(UInt(clamping: $2)))")
        public static func repeating(_ value: Element, every interval: Swift.Duration, count: (some BinaryInteger)?) -> Self {
            repeating(value, every: interval, count: count.map { Cardinal(UInt(clamping: $0)) })
        }

        @_disfavoredOverload
        @available(*, deprecated, message: "rewrite: repeating($0, every: $1, count: Cardinal(UInt(clamping: $2)), clock: $3)")
        public static func repeating(
            _ value: Element,
            every interval: Swift.Duration,
            count: (some BinaryInteger)?,
            clock: some Clock.Nonsending<Swift.Duration>
        ) -> Self {
            repeating(value, every: interval, count: count.map { Cardinal(UInt(clamping: $0)) }, clock: clock)
        }
    }

    extension Async.Stream {

        public func scan<Result: Sendable>(
            _ initial: sending Result,
            _ accumulator: @escaping @Sendable (Result, Element) -> Result
        ) -> Async.Stream<Result> {
            let captured = initial
            return Async.Stream<Result> { [self] in
                let state = Async.Stream<Element>.Scan.State(
                    stream: self,
                    initial: captured,
                    accumulator: accumulator
                )
                return Async.Stream<Result>.Iterator {
                    await state.next()
                }
            }
        }
    }

    extension Async.Stream {

        public func throttle(
            _ duration: Swift.Duration,
            clock: some Clock.Nonsending<Swift.Duration> = Swift::ContinuousClock()
        ) -> Self {
            Self { [self] in
                let state = Async.Stream<Element>.Throttle.State(
                    stream: self,
                    duration: duration,
                    clock: Clock.`Any`(clock)
                )
                return Iterator {
                    await state.next()
                }
            }
        }
    }

    extension Async.Stream {

        public static func timer(
            after delay: Swift.Duration,
            clock: some Clock.Nonsending<Swift.Duration> = Swift::ContinuousClock()
        ) -> Self where Element == Void {
            Self {
                let state = Async.Stream<Void>.Timer.State(delay: delay, clock: Clock.`Any`(clock))
                return Iterator {
                    await state.next()
                }
            }
        }
    }

    extension Async.Stream {

        public static func timer(
            after delay: Swift.Duration,
            value: Element,
            clock: some Clock.Nonsending<Swift.Duration> = Swift::ContinuousClock()
        ) -> Self {
            Self {
                let state = Async.Stream<Element>.Timer.Value.State(
                    delay: delay,
                    value: value,
                    clock: Clock.`Any`(clock)
                )
                return Iterator {
                    await state.next()
                }
            }
        }
    }

    extension Async.Stream {

        public static func unfold<State: Sendable>(
            _ initial: sending State,
            _ next: @escaping @Sendable (State) async -> (Element, State)?
        ) -> Self {
            let captured = initial
            return Self {
                let state = Async.Stream<Element>.Unfold.State(initial: captured, next: next)
                return Iterator {
                    await state.next()
                }
            }
        }
    }

    extension Async.Stream {

        public static func generate(
            _ generator: @escaping @Sendable () async -> Element?
        ) -> Self {
            Self {
                Iterator {
                    if Task.isCancelled { return nil }
                    return await generator()
                }
            }
        }
    }

    extension Async.Stream {

        public func delay(
            _ duration: Swift.Duration,
            clock: some Clock.Nonsending<Swift.Duration> = Swift::ContinuousClock()
        ) -> Self {
            let clock = Clock.`Any`(clock)
            return Self { [self] in
                let box = Async.Stream<Element>.Iterator.Box(makeAsyncIterator())
                return Iterator {
                    guard let element = await box.next() else { return nil }

                    do {
                        try await clock.sleep(for: duration)
                    } catch {}
                    if Task.isCancelled { return nil }
                    return element
                }
            }
        }
    }

    extension Async.Stream {

        public func timeout(
            _ duration: Swift.Duration,
            clock: some Clock.Nonsending<Swift.Duration> = Swift::ContinuousClock()
        ) -> Self {
            let clock = Clock.`Any`(clock)
            return Self { [self] in
                let box = Async.Stream<Element>.Iterator.Box(makeAsyncIterator())

                return Iterator {
                    let resolvedClock = clock
                    do {
                        return try await withThrowingTaskGroup(of: Element?.self) { group in
                            group.addTask {
                                await box.next()
                            }
                            group.addTask {
                                try await resolvedClock.sleep(
                                    until: resolvedClock.now.advanced(by: duration)
                                )
                                throw CancellationError()
                            }

                            if let result = try await group.next() {
                                group.cancelAll()
                                return result
                            }

                            return nil
                        }
                    } catch {

                        return nil
                    }
                }
            }
        }
    }

    extension Async.Stream {

        @discardableResult
        public func forward(to sender: Async.Channel<Element>.Unbounded.Sender) -> Task<Void, Never> {
            Task {
                forwarding: for await element in self {
                    do throws(Async.Channel<Element>.Error) {
                        try sender.send(element)
                    } catch {
                        break forwarding
                    }
                }
                sender.close()
            }
        }

        @discardableResult
        public func forward(to sender: Async.Channel<Element>.Bounded.Sender) -> Task<Void, Never> {
            Task {
                forwarding: for await element in self {
                    do throws(Async.Channel<Element>.Error) {
                        try await sender.send(element)
                    } catch {
                        break forwarding
                    }
                }
                sender.close()
            }
        }

        @discardableResult
        public func forward(to broadcast: Async.Broadcast<Element>) -> Task<Void, Never> {
            Task {
                for await element in self {
                    broadcast.send(element)
                }
                broadcast.finish()
            }
        }
    }

    extension Async.Stream {

        public init(from receiver: consuming Async.Channel<Element>.Unbounded.Receiver) {

            let elements = receiver.elements
            self.init {
                let box = Async.Stream<Element>.Iterator.Box(elements.makeAsyncIterator())
                return Iterator {
                    await box.next()
                }
            }
        }
    }

    extension Async.Stream {

        public init(from receiver: consuming Async.Channel<Element>.Bounded.Receiver) {
            let elements = receiver.elements
            self.init {
                let box = Async.Stream<Element>.Iterator.Box(elements.makeAsyncIterator())
                return Iterator {
                    await box.next()
                }
            }
        }
    }
#endif
