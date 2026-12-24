#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel where Element: ~Copyable {

            public struct Sender: ~Copyable, Sendable {

                let line: Line

                var end = End.cut

                init(_ line: Line) {
                    self.line = line
                    line.join()
                }

                deinit { line.leave(end) }
            }
        }

        extension Async.Channel.Sender where Element: ~Copyable {

            public var isAwaited: Bool { line.isAwaited }

            public func another() -> Self { Self(line) }

            public func send(_ element: consuming sending Element) async -> sending Async.Channel<Element, Failure>.Sent {
                await line.send(element)
            }

            public func offer(_ element: consuming sending Element) -> sending Async.Channel<Element, Failure>.Sent {
                line.offer(element)
            }

            public func push(_ element: consuming sending Element) -> sending Async.Channel<Element, Failure>.Pushed {
                line.push(element)
            }

            @discardableResult
            public func watch(
                _ call: @escaping @Sendable (Async.Channel<Element, Failure>.Room) -> Void
            ) -> Async.Channel<Element, Failure>.Watch {
                line.watch(call)
            }

            public consuming func finish() { end = .finished }

            public consuming func fail(_ failure: Failure) { end = .failed(failure) }
        }

    #endif
#endif
