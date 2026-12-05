#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel.Typed where Element: ~Copyable {
            public struct Receiver: ~Copyable, Sendable {
                @usableFromInline let raw: Async.Channel<Element>.Bounded.Receiver
                @usableFromInline let closer: Async.Channel<Element>.Bounded.Sender
                @usableFromInline let terminals: Terminal.Storage

                @usableFromInline
                init(
                    raw: consuming Async.Channel<Element>.Bounded.Receiver,
                    closer: Async.Channel<Element>.Bounded.Sender,
                    terminals: Terminal.Storage
                ) {
                    self.raw = raw
                    self.closer = closer
                    self.terminals = terminals
                }
            }
        }

        extension Async.Channel.Typed.Receiver where Element: ~Copyable {
            public func receive() async throws(Async.Channel<Element>.Typed<Failure>.Error) -> sending Element? {
                do throws(Async._ChannelError) {
                    if let element = try await raw.receive() {
                        return element
                    }
                } catch {
                    throw Async.Channel<Element>.Typed<Failure>.Error(raw: error, terminal: terminals.terminal(from: .sender))
                }

                if case .failed(let failure)? = terminals.terminal(from: .sender) {
                    throw .failed(failure)
                }
                return nil
            }

            public func finish() {
                guard terminals.install(.finished, from: .receiver) else { return }
                closer.close()
            }

            public func fail(_ failure: consuming Failure) {
                guard terminals.install(.failed(consume failure), from: .receiver) else { return }
                closer.close()
            }
        }

    #endif
#endif
