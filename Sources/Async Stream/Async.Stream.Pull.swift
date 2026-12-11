#if Clock
    public import Async
    public import Clock_Concurrency
    public import Ownership

    extension Async.Stream {
        @usableFromInline
        actor Pull {
            @usableFromInline
            let box: Async.Stream<Element>.Iterator.Box<Async.Stream<Element>.Iterator>

            var task: Task<Void, Never>?

            var ready: Element??

            var waiter: CheckedContinuation<Outcome, Never>?

            var timer: Task<Void, Never>?

            var generation: Int = 0

            var cancelled: Bool = false

            @usableFromInline
            init(box: Async.Stream<Element>.Iterator.Box<Async.Stream<Element>.Iterator>) {
                self.box = box
            }

            deinit {
                task?.cancel()
                timer?.cancel()
            }
        }
    }

    extension Async.Stream.Pull {
    }

    extension Async.Stream.Pull {
        @usableFromInline
        func next(
            until deadline: Clock.`Any`<Swift.Duration>.Instant?,
            clock: Clock.`Any`<Swift.Duration>
        ) async -> Outcome {
            if let outcome = takeReady() {
                return outcome
            }
            if cancelled || Task.isCancelled {
                cancel(generation: generation)
                return .upstreamComplete
            }

            startPullIfNeeded()
            generation += 1
            let current = generation

            return await withTaskCancellationHandler {
                await withCheckedContinuation { (continuation: CheckedContinuation<Outcome, Never>) in
                    register(continuation, generation: current, deadline: deadline, clock: clock)
                }
            } onCancel: {
                // swift-linter:disable:next discarded task
                // REASON: the cancellation handler is synchronous and nonisolated, so its wake-up hops onto the actor in a task; that task holds nothing and ends after one call.
                Task { await self.cancel(generation: current) }
            }
        }

        func takeReady() -> Outcome? {
            guard let result = ready else { return nil }
            ready = nil
            guard let element = result else {
                ready = .some(nil)
                return .upstreamComplete
            }
            return .element(element)
        }

        func startPullIfNeeded() {
            guard task == nil, ready == nil else { return }
            let box = self.box
            task = Task { [weak self] in
                let element = await box.next()
                await self?.deliver(element)
            }
        }

        func register(
            _ continuation: CheckedContinuation<Outcome, Never>,
            generation current: Int,
            deadline: Clock.`Any`<Swift.Duration>.Instant?,
            clock: Clock.`Any`<Swift.Duration>
        ) {
            if cancelled {
                continuation.resume(returning: .upstreamComplete)
                return
            }
            if let outcome = takeReady() {
                continuation.resume(returning: outcome)
                return
            }
            waiter = continuation
            if let deadline {
                timer = Task { [weak self] in
                    do {
                        try await clock.sleep(until: deadline)
                    } catch {}
                    await self?.expire(generation: current)
                }
            }
        }

        func deliver(_ element: Element?) {
            task = nil
            ready = .some(element)
            if let continuation = waiter, let outcome = takeReady() {
                waiter = nil
                timer?.cancel()
                timer = nil
                continuation.resume(returning: outcome)
            }
        }

        func expire(generation current: Int) {
            guard current == generation, let continuation = waiter else { return }
            waiter = nil
            timer = nil
            continuation.resume(returning: .timerExpired)
        }

        func cancel(generation current: Int) {
            cancelled = true
            task?.cancel()
            task = nil
            timer?.cancel()
            timer = nil
            guard current == generation, let continuation = waiter else { return }
            waiter = nil
            continuation.resume(returning: .upstreamComplete)
        }
    }
#endif
