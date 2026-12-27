#if Dictionary
    #if !hasFeature(Embedded)

        import Dictionary
        import Dictionary_Ordered
        import Hash_Table_Indexed
        import Deque
        import Buffer
        import Buffer_Linear
        import Buffer_Ring
        import Memory
        import Buffer_Sharing
        import Storage
        import Store
        import Index

        extension Async.Broadcast.Subscription {

            public struct Iterator: Sendable {
                let membership: Async.Broadcast<Element, Failure>.Membership
            }
        }

        extension Async.Broadcast.Subscription.Iterator: AsyncIteratorProtocol {

            nonisolated(nonsending)
                public mutating func next() async throws(Async.Broadcast<Element, Failure>.Interruption) -> Element?
            {

                let broadcast = membership.broadcast
                let id = membership.id

                let (ready, token) = broadcast._state.withLock { state in
                    let outcome = state.next(for: id)
                    return (outcome, outcome == nil ? state.issue() : 0)
                }

                let result = if let ready { ready } else { await Self.wait(in: broadcast, for: id, as: token) }

                switch result {
                case .element(let e): return e
                case .finished: return nil
                case .failed(let failure): throw .failed(failure)
                case .cancelled: throw .cancelled
                }
            }

            nonisolated(nonsending)
                static func wait(
                    in broadcast: Async.Broadcast<Element, Failure>,
                    for id: UInt64,
                    as token: UInt64
                ) async -> Async.Broadcast<Element, Failure>.Next.Outcome
            {
                await withTaskCancellationHandler {
                    await withCheckedContinuation { continuation in
                        let wait = Async.Broadcast<Element, Failure>.Wait(token: token, continuation: continuation)
                        let outcome = broadcast._state.withLock { state -> Async.Broadcast<Element, Failure>.Next.Outcome? in
                            if let outcome = state.next(for: id) { return outcome }
                            guard !Task.isCancelled else { return .cancelled }
                            _ = state.subscribers.modify(forKey: id) { $0.add(wait) }
                            return nil
                        }
                        if let outcome { wait.end(outcome) }
                    }
                } onCancel: {
                    broadcast._state.withLock { state in state.cancel(subscriber: id, token: token) }?.end(.cancelled)
                }
            }
        }

    #endif
#endif
