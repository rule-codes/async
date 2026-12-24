#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel where Element: ~Copyable {

            public struct Receiver: ~Copyable, Sendable {

                let line: Line

                var isShared = false

                init(_ line: Line) { self.line = line }

                deinit {
                    if !isShared { line.abandon() }
                }
            }
        }

        extension Async.Channel.Receiver where Element: ~Copyable {

            public var isReady: Bool { line.isReady }

            public mutating func poll() -> sending Element? { line.poll() }

            public consuming func share() -> Shared {
                isShared = true
                return Shared(line)
            }
        }

        extension Async.Channel.Receiver: Iterator.Async.`Protocol` where Element: ~Copyable {

            public mutating func next() async throws(Async.Channel<Element, Failure>.Interruption) -> sending Element? {
                try await line.receive()
            }
        }

    #endif
#endif
