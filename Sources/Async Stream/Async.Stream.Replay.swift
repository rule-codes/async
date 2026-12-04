#if Clock
    public import Async
    internal import Standard_Library_Extensions

    extension Async.Stream {

        public enum Replay {}
    }

    extension Async.Stream {

        public func replay(bufferSize: Cardinal) -> Self {
            replay(instrumented: bufferSize).stream
        }

        @_disfavoredOverload
        @available(*, deprecated, message: "rewrite: replay(bufferSize: Cardinal(UInt(clamping: $0)))")
        public func replay(bufferSize: some BinaryInteger) -> Self {
            replay(bufferSize: Cardinal(UInt(clamping: bufferSize)))
        }

        /// Replays with `bufferSize`, and gives with the stream the number of its live subscriptions, for tests.
        package func replay(
            instrumented bufferSize: Cardinal
        ) -> (stream: Self, subscriptionCount: @Sendable () async -> Int) {
            let state = Async.Stream<Element>.Replay.State(bufferSize: Int(clamping: bufferSize))

            let forwardingTask = Task { [self] in
                await state.run { state in
                    for await element in self {

                        await state.send(element)
                    }
                    await state.finish()
                }
            }
            let connection = Async.Stream<Element>.Replay.Connection(forwardingTask)

            let stream = Self {

                let wrapper = Async.Stream<Element>.Replay.Cursor(state: state, connection: connection)
                return Iterator {
                    await wrapper.next()
                }
            }
            return (stream, { await state.subscriptionCount })
        }
    }
#endif
