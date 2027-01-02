#if !hasFeature(Embedded)
    internal import Lock
    internal import Ownership

    extension Async.Shutdown.Sequence {

        final class Relay: Sendable {

            // SAFETY: a request and a cancellation are synchronous and run on any thread, so an actor cannot hold the state; the two waiting continuations change together with the end, which an atomic cannot do.
            let state = Lock(State())
        }
    }

    extension Async.Shutdown.Sequence.Relay {

        var isCancelled: Bool {
            state.withLock { $0.isCancelled }
        }

        func start(_ base: Ownership.Mutable<Base.AsyncIterator>.Unchecked) {
            let task = Task {
                while await asked() {
                    do throws(Base.Failure) {
                        answer(.success(try await base.mutable.value.next(isolation: nil)))
                    } catch {
                        answer(.failure(error))
                    }
                }
            }
            state.withLock { $0.task = task }
        }

        nonisolated(nonsending)
            func element() async -> Result<Base.Element?, Base.Failure>
        {
            await withTaskCancellationHandler {
                await unsafe withUnsafeContinuation { continuation in
                    let (isOver, producer) = unsafe state.withLock { state -> (Bool, UnsafeContinuation<Bool, Never>?) in
                        guard !state.isOver else { return (true, nil) }
                        unsafe state.consumer = continuation
                        let producer = unsafe state.producer
                        unsafe state.producer = nil
                        state.isAsked = unsafe producer == nil
                        return unsafe (false, producer)
                    }
                    if isOver { unsafe continuation.resume(returning: .success(nil)) }
                    unsafe producer?.resume(returning: true)
                }
            } onCancel: {
                let task = state.withLock { state in
                    state.isCancelled = true
                    return state.task
                }
                task?.cancel()
            }
        }

        func request() {
            let (consumer, producer, task) = unsafe state.withLock { state in
                state.isOver = true
                let consumer = unsafe state.consumer
                let producer = unsafe state.producer
                unsafe state.consumer = nil
                unsafe state.producer = nil
                return unsafe (consumer, producer, state.task)
            }
            unsafe consumer?.resume(returning: .success(nil))
            unsafe producer?.resume(returning: false)
            task?.cancel()
        }

        func stop() {
            let producer = unsafe state.withLock { state in
                state.isOver = true
                let producer = unsafe state.producer
                unsafe state.producer = nil
                return unsafe producer
            }
            unsafe producer?.resume(returning: false)
        }

        nonisolated(nonsending) private func asked() async -> Bool {
            await unsafe withUnsafeContinuation { continuation in
                let isAsked = state.withLock { state -> Bool? in
                    guard !state.isOver else { return false }
                    guard state.isAsked else {
                        unsafe state.producer = continuation
                        return nil
                    }
                    state.isAsked = false
                    return true
                }
                if let isAsked { unsafe continuation.resume(returning: isAsked) }
            }
        }

        private func answer(_ result: sending Result<Base.Element?, Base.Failure>) {
            let consumer = unsafe state.withLock { state in
                let consumer = unsafe state.consumer
                unsafe state.consumer = nil
                return unsafe consumer
            }
            unsafe consumer?.resume(returning: result)
        }
    }
#endif
