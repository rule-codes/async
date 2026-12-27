import Synchronization
public import _Concurrency

extension Async {

    public final class Bell: Sendable {

        // SAFETY: a ring and a cancellation are synchronous and change the flag and the one waiter together, which an actor or one atomic cannot.
        let state = Mutex<(rung: Bool, waiter: CheckedContinuation<Void, Never>?)>((false, nil))

        public init() {}
    }
}

extension Async.Bell {

    public func ring() {
        let waiter = state.withLock { state -> CheckedContinuation<Void, Never>? in
            guard let waiter = state.waiter else {
                state.rung = true
                return nil
            }
            state.waiter = nil
            return waiter
        }
        waiter?.resume()
    }

    public func wait<Clock: _Concurrency::Clock>(
        _ interval: Swift::Duration,
        least: Swift::Duration,
        clock: Clock
    ) async where Clock.Duration == Swift::Duration {
        let began = clock.now
        await withTaskGroup(of: Void.self) { group in
            group.addTask {
                await Async.sleep(for: interval, clock: clock)
            }
            group.addTask {
                await self.rung()
                let passed = Swift::max(.zero, began.duration(to: clock.now))
                guard passed < least else { return }
                await Async.sleep(for: least - passed, clock: clock)
            }
            await group.next()
            group.cancelAll()
        }
        state.withLock { $0.rung = false }
    }

    func rung() async {
        await withTaskCancellationHandler {
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                let ended = state.withLock { state -> CheckedContinuation<Void, Never>? in
                    if state.rung || Task.isCancelled {
                        state.rung = false
                        return continuation
                    }
                    defer { state.waiter = continuation }
                    return state.waiter
                }
                ended?.resume()
            }
        } onCancel: {
            let waiter = state.withLock { state -> CheckedContinuation<Void, Never>? in
                defer { state.waiter = nil }
                return state.waiter
            }
            waiter?.resume()
        }
    }
}
