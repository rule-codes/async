#if Dictionary
    #if !hasFeature(Embedded)

        import Dictionary
        import Dictionary_Ordered
        import Hash_Table_Indexed
        import Queue
        import Deque
        import Buffer
        import Buffer_Linear
        import Buffer_Ring
        import Memory
        import Buffer_Sharing
        import Storage
        import Store
        import Index
        import Synchronization

        extension Async {

            public final class Broadcast<Element: Sendable, Failure: Swift::Error>: Sendable {
                // SAFETY: send is synchronous and reaches every subscriber, and a subscriber ends from a synchronous call, so an actor cannot hold them; the subscribers and their buffers change together, which an atomic cannot do.
                let _state: Lock<State>
                private let limit: UInt64?
                private let onLoss: (@Sendable (Loss) -> Void)?

                public init(
                    replay: Cardinal = .zero,
                    bound: Bound = .newest(64),
                    onLoss: (@Sendable (Loss) -> Void)? = nil
                ) {
                    self.limit = bound.limit
                    self._state = Lock(State(replay: UInt64(Int(clamping: replay))))
                    self.onLoss = onLoss
                }
            }
        }

        extension Async.Broadcast {

            public convenience init(
                current: Element,
                bound: Bound = .newest(64),
                onLoss: (@Sendable (Loss) -> Void)? = nil
            ) {
                self.init(replay: .one, bound: bound, onLoss: onLoss)
                send(current)
            }

            public var current: Element? {
                _state.withLock { state in
                    guard state.replay > 0, state.next.index > 0 else { return nil }
                    return state.buffer[State.slot(state.held - 1)].element
                }
            }
        }

        extension Async.Broadcast {

            public func send(_ element: sending Element) {
                let (continuationsToResume, lossEvents):
                    (
                        [(CheckedContinuation<Next.Outcome, Never>, Element)], [Loss]
                    ) = _state.withLock { state in
                        guard state.end == nil else { return ([], []) }

                        state.buffer.push((state.next.index, element), to: .back)
                        state.next.index += 1
                        let end = state.next.index

                        var floor = state.replayed
                        var laggingIds: [UInt64] = []
                        var wakeIds: [UInt64] = []
                        state.subscribers.forEach { id, subscriber in
                            guard subscriber.continuation == nil else {
                                wakeIds.append(id)
                                return
                            }
                            let oldest = subscriber.oldest(before: end)
                            if subscriber.cursor < oldest { laggingIds.append(id) }
                            floor = Swift::min(floor, Swift::max(subscriber.cursor, oldest))
                        }

                        var lossEvents: [Loss] = []
                        for id in laggingIds {
                            _ = state.subscribers.modify(forKey: id) { subscriber in
                                let oldest = subscriber.oldest(before: end)
                                lossEvents.append(
                                    Loss(
                                        subscriberID: id,
                                        droppedCount: Cardinal(UInt(oldest - subscriber.cursor)),
                                        resumingAtIndex: oldest,
                                        reason: .capacityLimit
                                    )
                                )
                                subscriber.cursor = oldest
                            }
                        }

                        var toResume: [(CheckedContinuation<Next.Outcome, Never>, Element)] = []
                        for id in wakeIds {
                            _ = state.subscribers.modify(forKey: id) { subscriber in
                                if let cont = subscriber.continuation {
                                    subscriber.cursor = end
                                    subscriber.continuation = nil
                                    toResume.append((cont, element))
                                }
                            }
                        }

                        state.release(below: floor)
                        return (toResume, lossEvents)
                    }

                if let onLoss {
                    for event in lossEvents {
                        onLoss(event)
                    }
                }

                for (continuation, element) in continuationsToResume {
                    continuation.resume(returning: .element(element))
                }
            }

            public func finish() { end(.finished) }

            public func fail(_ failure: Failure) { end(.failed(failure)) }

            public var isFinished: Bool {
                _state.withLock { $0.end != nil }
            }

            private func end(_ end: End) {
                let continuationsToResume: [CheckedContinuation<Next.Outcome, Never>] = _state.withLock { state in
                    guard state.end == nil else { return [] }
                    state.end = end

                    var waitingIds: [UInt64] = []
                    state.subscribers.forEach { id, subscriber in
                        if subscriber.continuation != nil { waitingIds.append(id) }
                    }

                    return waitingIds.compactMap { state.subscribers.remove(forKey: $0)?.continuation }
                }

                for continuation in continuationsToResume {
                    continuation.resume(returning: end.outcome)
                }
            }
        }

        extension Async.Broadcast {

            public func subscribe() -> Subscription { subscribe(limit: limit) }

            public func subscribe(bound: Bound) -> Subscription { subscribe(limit: bound.limit) }

            private func subscribe(limit: UInt64?) -> Subscription {
                let id = _state.withLock { state -> UInt64 in
                    state.subscriber.seed += 1
                    let id = state.subscriber.seed
                    var subscriber = Subscriber(cursor: 0, limit: limit, continuation: nil)
                    subscriber.cursor = Swift::max(state.replayed, subscriber.oldest(before: state.next.index))
                    state.subscribers.insert(key: id, value: subscriber)
                    return id
                }
                return Subscription(membership: Membership(broadcast: self, id: id))
            }

            func leave(_ id: UInt64) {
                let continuation = _state.withLock { state in state.leave(id) }
                continuation?.resume(returning: .finished)
            }
        }

    #endif
#endif
