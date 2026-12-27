#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel where Element: ~Copyable {

            public struct Receiver: ~Copyable, Sendable {

                @usableFromInline
                let line: Line

                @usableFromInline
                var isHandedOn = false

                @inlinable
                init(_ line: Line) { self.line = line }

                @inlinable
                deinit {
                    if !isHandedOn { line.abandon() }
                }
            }
        }

        extension Async.Channel.Receiver where Element: ~Copyable {

            public var isReady: Bool { line.isReady }

            @inlinable
            public mutating func poll() -> sending Element? { line.poll() }

            @inlinable
            public consuming func hold() -> Held {
                isHandedOn = true
                return Held(line)
            }

            @inlinable
            public consuming func share() -> Shared {
                isHandedOn = true
                return Shared(line)
            }
        }

        extension Async.Channel.Receiver: Iterator.Async.`Protocol` where Element: ~Copyable {

            @inlinable
            public mutating func next() async throws(Async.Channel<Element, Failure>.Interruption) -> sending Element? {
                try await line.receive()
            }
        }

    #endif
#endif
