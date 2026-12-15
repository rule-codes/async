#if Bytes
    internal import Async
    import Async_Channel
    import Async_Semaphore
    import Byte
    import Cardinal
    import Index
    import Lock

    extension Async.Bytes.Channel {
        final class Gate: Sendable {

            let capacity: Index<Byte>.Count
            // swift-linter:disable:next lock without reason
            // REASON: a one-permit semaphore is a lock held across an await: it keeps one call at a time while that call awaits upstream, which neither Mutex nor an actor, which is reentrant, can do.
            let turn: Async.Semaphore
            let bytes: Async.Semaphore
            // swift-linter:disable:next lock without reason
            // REASON: terminate(_:) is synchronous and runs on any thread, so an actor cannot hold the end of the channel; the terminal is a value of any failure, which does not fit an atomic.
            let state: Lock<State>

            init(capacity: Index<Byte>.Count) {
                precondition(capacity != .zero)
                self.capacity = capacity
                self.turn = Async.Semaphore(capacity: 1)
                self.bytes = Async.Semaphore(capacity: capacity.underlying)
                self.state = Lock(State(terminal: nil))
            }

        }
    }

    extension Async.Bytes.Channel.Gate {
        func reserve(_ count: Index<Byte>.Count) async throws(Async.Bytes.Channel<Failure>.Error) -> Async.Bytes.Channel<Failure>.Reservation {
            guard count <= capacity else {
                if let terminal = state.withLock({ $0.terminal }) {
                    throw Self.error(terminal)
                }
                throw .full
            }
            do throws(Async.Semaphore.Error) {
                try await turn.wait()
            } catch {
                throw terminalError(fallback: error)
            }

            var acquired = 0
            do throws(Async.Semaphore.Error) {
                while acquired < Int(clamping: count) {
                    try await bytes.wait()
                    acquired += 1
                }
            } catch {
                while acquired > 0 {
                    bytes.signal()
                    acquired -= 1
                }
                turn.signal()
                throw terminalError(fallback: error)
            }

            let terminal = state.withLock { $0.terminal }
            turn.signal()
            if let terminal {
                while acquired > 0 {
                    bytes.signal()
                    acquired -= 1
                }
                throw Self.error(terminal)
            }
            return Async.Bytes.Channel<Failure>.Reservation(semaphore: bytes, count: Int(clamping: count))
        }

        func terminate(_ terminal: Terminal) -> Bool {
            let installed = state.withLock { state in
                guard state.terminal == nil else { return false }
                state.terminal = terminal
                return true
            }
            if installed {
                turn.shutdown()
                bytes.shutdown()
            }
            return installed
        }

        private func terminalError(
            fallback: Async.Semaphore.Error
        ) -> Async.Bytes.Channel<Failure>.Error {

            if let terminal = state.withLock({ $0.terminal }) {
                return Self.error(terminal)
            }

            switch fallback {
            case .cancelled: return .cancelled
            case .shutdown: return .closed
            case .timeout: return .cancelled
            }

        }

        private static func error(
            _ terminal: Terminal
        ) -> Async.Bytes.Channel<Failure>.Error {

            switch terminal {
            case .finished: return .finished
            case .failed(let failure): return .failed(failure)
            }

        }
    }

#endif
