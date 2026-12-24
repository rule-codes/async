#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel.Receiver where Element: ~Copyable {

            public final class Shared: Sendable {

                let line: Async.Channel<Element, Failure>.Line

                init(_ line: Async.Channel<Element, Failure>.Line) { self.line = line }

                deinit { line.abandon() }
            }
        }

        extension Async.Channel.Receiver.Shared where Element: ~Copyable {

            public var isReady: Bool { line.isReady }

            public func poll() -> sending Element? { line.poll() }
        }

        extension Async.Channel.Receiver.Shared: Iterator.Async.`Protocol` where Element: ~Copyable {

            public func next() async throws(Async.Channel<Element, Failure>.Interruption) -> sending Element? {
                try await line.share()
            }
        }

    #endif
#endif
