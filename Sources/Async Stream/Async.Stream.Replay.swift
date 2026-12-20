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

        package func replay(
            instrumented bufferSize: Cardinal
        ) -> (stream: Self, subscriptionCount: @Sendable () async -> Int) {
            let state = Async.Stream<Element>.Replay.State(bufferSize: Int(clamping: bufferSize))

            let forwardingTask = Task { [self] in
                for await element in self {
                    state.send(element)
                }
                state.finish()
            }
            let connection = Async.Stream<Element>.Replay.Connection(forwardingTask)

            let stream = Self {

                let wrapper = Async.Stream<Element>.Replay.Cursor(state: state, connection: connection)
                return Iterator {
                    await wrapper.next()
                }
            }
            return (stream, { state.subscriptionCount })
        }
    }
#endif
