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
                let publication: Async.Publication<Async.Broadcast<Element, Failure>.Wait>
            }
        }

        extension Async.Broadcast.Subscription.Iterator: AsyncIteratorProtocol {

            nonisolated(nonsending)
                public mutating func next() async throws(Async.Broadcast<Element, Failure>.Interruption) -> Element?
            {

                let broadcast = membership.broadcast
                let id = membership.id

                let publication = self.publication
                _ = publication.take()

                let result: Async.Broadcast<Element, Failure>.Next.Outcome = await withTaskCancellationHandler {
                    await withCheckedContinuation { continuation in

                        let (immediateResult, installedWait): (Async.Broadcast<Element, Failure>.Next.Outcome?, Async.Broadcast<Element, Failure>.Wait?) =
                            broadcast._state.withLock { state in
                                let first = state.first
                                let resolved = state.subscribers.modify(forKey: id) {
                                    subscriber -> (
                                        Async.Broadcast<Element, Failure>.Next.Outcome?,
                                        Async.Broadcast<Element, Failure>.Wait?
                                    ) in

                                    let cursor = subscriber.cursor
                                    if cursor < state.next.index {
                                        subscriber.cursor += 1
                                        return (.element(state.buffer[Async.Broadcast<Element, Failure>.State.slot(cursor - first)].element), nil)
                                    }

                                    if let end = state.end {
                                        return (end.outcome, nil)
                                    }

                                    precondition(subscriber.continuation == nil)
                                    subscriber.wait.token &+= 1
                                    let token = subscriber.wait.token
                                    subscriber.continuation = continuation
                                    return (nil, Async.Broadcast<Element, Failure>.Wait(token: token))
                                }

                                switch resolved?.0 {
                                case .element: state.read()
                                case .finished, .failed: _ = state.leave(id)
                                case .cancelled, nil: break
                                }

                                return resolved ?? (.finished, nil)
                            }

                        if let result = immediateResult {
                            continuation.resume(returning: result)
                            return
                        }

                        if let w = installedWait {
                            publication.publish(w)

                            if Task.isCancelled {
                                if let taken = publication.take() {

                                    let cancelled = broadcast._state.withLock { state in
                                        state.cancel(subscriber: id, token: taken.token)
                                    }
                                    cancelled?.resume(returning: .cancelled)
                                    return
                                }
                            }
                        }

                    }
                } onCancel: { [publication, broadcast, id] in

                    guard let taken = publication.take() else { return }

                    let cancelled = broadcast._state.withLock { state in
                        state.cancel(subscriber: id, token: taken.token)
                    }

                    cancelled?.resume(returning: .cancelled)
                }

                switch result {
                case .element(let e): return e
                case .finished: return nil
                case .failed(let failure): throw .failed(failure)
                case .cancelled: throw .cancelled
                }
            }
        }

    #endif
#endif
