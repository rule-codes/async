#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel where Element: ~Copyable {

            public struct Sender: ~Copyable, Sendable {

                @usableFromInline
                let line: Line

                @usableFromInline
                var end = End.cut

                @inlinable
                init(_ line: Line) {
                    self.line = line
                    line.join()
                }

                @inlinable
                deinit { line.leave(end) }
            }
        }

        extension Async.Channel.Sender where Element: ~Copyable {

            public var isAwaited: Bool { line.isAwaited }

            @inlinable
            public func another() -> Self { Self(line) }

            @inlinable
            public func send(_ element: consuming sending Element) async -> sending Async.Channel<Element, Failure>.Sent {
                await line.send(element)
            }

            @inlinable
            public func offer(_ element: consuming sending Element) -> sending Async.Channel<Element, Failure>.Sent {
                line.offer(element)
            }

            @inlinable
            public func push(_ element: consuming sending Element) -> sending Async.Channel<Element, Failure>.Pushed {
                line.push(element)
            }

            @discardableResult
            @inlinable
            public func watch(
                _ call: @escaping @Sendable (Async.Channel<Element, Failure>.Room) -> Void
            ) -> Async.Channel<Element, Failure>.Watch {
                line.watch(call)
            }

            @inlinable
            public consuming func finish() { end = .finished }

            @inlinable
            public consuming func fail(_ failure: Failure) { end = .failed(failure) }
        }

    #endif
#endif
