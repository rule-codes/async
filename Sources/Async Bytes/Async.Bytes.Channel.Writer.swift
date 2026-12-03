#if Bytes
    public import Async_Primitive
    public import Async_Channel
    import Byte
    import Synchronization

    extension Async.Bytes.Channel {
        /// The outbound endpoint for owned byte chunks.
        public struct Writer: Sendable {
            enum Backend: Sendable {
                case bounded(Async.Channel<Accepted>.Typed<Failure>.Sender, Gate)
                case rendezvous(Async.Channel<Async.Bytes.Chunk>.Typed<Failure>.Rendezvous.Sender)
            }

            let backend: Backend

            init(_ backend: Backend) {
                self.backend = backend
            }
        }
    }

    extension Async.Bytes.Channel.Writer {
        /// Sends one whole chunk while preserving ownership on rejection.
        ///
        /// A chunk larger than the channel's byte capacity can never fit and is
        /// rejected with ``Byte/Channel/Error/full`` and handed back.
        public func send(_ chunk: consuming sending Async.Bytes.Chunk) async -> Send.Outcome {
            switch backend {
            case .rendezvous(let sender):
                switch await sender.send(consume chunk) {
                case .sent:
                    return .sent

                case .rejected(let rejected, let error):
                    return .rejected(consume rejected, error)
                }

            case .bounded(let sender, let gate):
                let count = chunk.count
                let slot = Async.Bytes.Channel<Failure>.Accepted.Slot(consume chunk)
                do throws(Async.Bytes.Channel<Failure>.Error) {
                    let reservation = try await gate.reserve(count)
                    try await sender.send(Async.Bytes.Channel<Failure>.Accepted(chunk: slot, reservation: consume reservation))
                    return .sent
                } catch {
                    return .rejected(slot.take(), error)
                }
            }
        }

        /// Half-closes this outbound direction while inbound remains drainable.
        public func finish() {
            switch backend {
            case .rendezvous(let sender): sender.finish()

            case .bounded(let sender, let gate):
                if gate.terminate(.finished) { sender.finish() }
            }
        }

        /// Fails this outbound direction after its accepted chunks drain.
        public func fail(_ failure: Failure) {
            switch backend {
            case .rendezvous(let sender): sender.fail(failure)

            case .bounded(let sender, let gate):
                if gate.terminate(.failed(failure)) { sender.fail(failure) }
            }
        }
    }

    extension Async.Bytes.Channel.Writer {
    }

    extension Async.Bytes.Channel.Writer.Send {
    }
#endif
