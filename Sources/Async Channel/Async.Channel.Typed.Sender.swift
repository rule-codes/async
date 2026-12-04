#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel.Typed where Element: ~Copyable {
            public struct Sender: Sendable {
                @usableFromInline let raw: Async.Channel<Element>.Bounded.Sender
                @usableFromInline let terminals: Terminal.Storage

                @usableFromInline
                init(raw: Async.Channel<Element>.Bounded.Sender, terminals: Terminal.Storage) {
                    self.raw = raw
                    self.terminals = terminals
                }
            }
        }

        extension Async.Channel.Typed.Sender where Element: ~Copyable {
            public func send(_ element: consuming sending Element) async throws(Async.Channel<Element>.Typed<Failure>.Error) {
                if let terminal = terminals.terminal(from: .receiver) ?? terminals.terminal(from: .sender) {
                    throw Async.Channel<Element>.Typed<Failure>.Error(terminal: terminal)
                }

                do throws(Async._ChannelError) {
                    try await raw.send(consume element)
                } catch {
                    throw Async.Channel<Element>.Typed<Failure>.Error(raw: error, terminal: terminals.terminal(from: .receiver) ?? terminals.terminal(from: .sender))
                }
            }

            public func finish() {
                guard terminals.install(.finished, from: .sender) else { return }
                raw.close()
            }

            public func fail(_ failure: consuming Failure) {
                guard terminals.install(.failed(consume failure), from: .sender) else { return }
                raw.close()
            }
        }

    #endif
#endif
