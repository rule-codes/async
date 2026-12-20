#if Clock
    public import Async
    public import Clock_Concurrency
    public import Ownership

    extension Async.Stream {
        @usableFromInline
        final class Pull: Sendable {
            @usableFromInline
            let box: Async.Stream<Element>.Iterator.Box<Async.Stream<Element>.Iterator>

            // SAFETY: a cancellation handler ends the waiting next synchronously, so an actor cannot hold the waiter; the waiter, the ready element, the pull and timer tasks and the generation change together, which an atomic cannot do.
            let storage: Lock<Storage>

            @usableFromInline
            init(box: Async.Stream<Element>.Iterator.Box<Async.Stream<Element>.Iterator>) {
                self.box = box
                self.storage = Lock(Storage())
            }

            deinit {
                storage.withLock { storage in
                    storage.task?.cancel()
                    storage.timer?.cancel()
                }
            }
        }
    }

    extension Async.Stream.Pull {
        @usableFromInline
        func next(
            until deadline: Clock.`Any`<Swift.Duration>.Instant?,
            clock: Clock.`Any`<Swift.Duration>
        ) async -> Outcome {
            let step = storage.withLock { storage -> Step in
                if let outcome = storage.takeReady() {
                    return .done(outcome)
                }
                if storage.cancelled || Task.isCancelled {
                    storage.cancel(generation: storage.generation)
                    return .done(.upstreamComplete)
                }
                if storage.task == nil, storage.ready == nil {
                    let box = self.box
                    storage.task = Task { [weak self] in
                        let element = await box.next()
                        self?.deliver(element)
                    }
                }
                storage.generation += 1
                return .wait(generation: storage.generation)
            }
            switch step {
            case .done(let outcome):
                return outcome

            case .wait(let current):
                return await withTaskCancellationHandler {
                    await withCheckedContinuation { (continuation: CheckedContinuation<Outcome, Never>) in
                        register(continuation, generation: current, deadline: deadline, clock: clock)
                    }
                } onCancel: {
                    cancel(generation: current)
                }
            }
        }

        func register(
            _ continuation: CheckedContinuation<Outcome, Never>,
            generation current: Int,
            deadline: Clock.`Any`<Swift.Duration>.Instant?,
            clock: Clock.`Any`<Swift.Duration>
        ) {
            storage.withLock { storage in
                if storage.cancelled {
                    continuation.resume(returning: .upstreamComplete)
                    return
                }
                if let outcome = storage.takeReady() {
                    continuation.resume(returning: outcome)
                    return
                }
                storage.waiter = continuation
                if let deadline {
                    storage.timer = Task { [weak self] in
                        do {
                            try await clock.sleep(until: deadline)
                        } catch {}
                        self?.expire(generation: current)
                    }
                }
            }
        }

        func deliver(_ element: Element?) {
            storage.withLock { storage in
                storage.task = nil
                storage.ready = .some(element)
                if let waiter = storage.waiter, let outcome = storage.takeReady() {
                    storage.waiter = nil
                    storage.timer?.cancel()
                    storage.timer = nil
                    waiter.resume(returning: outcome)
                }
            }
        }

        func expire(generation current: Int) {
            storage.withLock { storage in
                guard current == storage.generation, let waiter = storage.waiter else { return }
                storage.waiter = nil
                storage.timer = nil
                waiter.resume(returning: .timerExpired)
            }
        }

        func cancel(generation current: Int) {
            storage.withLock { $0.cancel(generation: current) }
        }
    }
#endif
