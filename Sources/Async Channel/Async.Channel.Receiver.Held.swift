#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel.Receiver where Element: ~Copyable {

            public struct Held: ~Copyable, Sendable {

                @usableFromInline
                let line: Async.Channel<Element, Failure>.Line

                @inlinable
                init(_ line: Async.Channel<Element, Failure>.Line) { self.line = line }

                @inlinable
                deinit { line.abandon() }
            }
        }

        extension Async.Channel.Receiver.Held where Element: ~Copyable {

            public var isReady: Bool { line.isReady }

            @inlinable
            public func poll() -> sending Element? { line.poll() }

            @inlinable
            public func abandon() { line.abandon() }
        }

        extension Async.Channel.Receiver.Held: Iterator.Async.`Protocol` where Element: ~Copyable {

            @inlinable
            public func next() async throws(Async.Channel<Element, Failure>.Interruption) -> sending Element? {
                try await line.share()
            }
        }

    #endif
#endif
