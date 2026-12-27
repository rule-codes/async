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
                    self._state = Lock(State(replay: UInt64(clamping: UInt(replay))))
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
                    return state.element(at: state.next.index - 1)
                }
            }
        }

        extension Async.Broadcast {

            public func send(_ element: sending Element) {
                let (woken, lossEvents): ([Wait], [Loss]) = _state.withLock { state in
                    guard state.end == nil else { return ([], []) }

                    state.buffer.push((state.next.index, element), to: .back)
                    state.next.index += 1
                    let end = state.next.index

                    var floor = state.replayed
                    var lagging: [(id: UInt64, dropped: UInt64, oldest: UInt64)] = []
                    var wakeIds: [UInt64] = []
                    state.subscribers.forEach { id, subscriber in
                        guard subscriber.wait == nil else {
                            wakeIds.append(id)
                            return
                        }
                        let oldest = subscriber.oldest(before: end)
                        let cursor = subscriber.cursor
                        if cursor < oldest { lagging.append((id, oldest - cursor, oldest)) }
                        floor = Swift::min(floor, Swift::max(cursor, oldest))
                    }

                    var lossEvents: [Loss] = []
                    for (id, dropped, oldest) in lagging {
                        lossEvents.append(
                            Loss(subscriberID: id, droppedCount: Cardinal(UInt(clamping: dropped)), resumingAtIndex: oldest, reason: .capacityLimit)
                        )
                        _ = state.subscribers.modify(forKey: id) { $0.cursor = oldest }
                    }

                    var woken: [Wait] = []
                    for id in wakeIds {
                        let wait = state.subscribers.modify(forKey: id) { subscriber -> Wait? in
                            subscriber.cursor = end
                            return subscriber.wake()
                        }
                        if case let wait?? = wait { woken.append(wait) }
                    }

                    state.release(below: floor)
                    return (woken, lossEvents)
                }

                if let onLoss {
                    for event in lossEvents {
                        onLoss(event)
                    }
                }

                for wait in woken { wait.end(.element(element)) }
            }

            public func finish() { end(.finished) }

            public func fail(_ failure: Failure) { end(.failed(failure)) }

            public var isFinished: Bool {
                _state.withLock { $0.end != nil }
            }

            private func end(_ end: End) {
                let waiting: [Subscriber] = _state.withLock { state in
                    guard state.end == nil else { return [] }
                    state.end = end

                    var waitingIds: [UInt64] = []
                    state.subscribers.forEach { id, subscriber in
                        if subscriber.wait != nil { waitingIds.append(id) }
                    }

                    return waitingIds.compactMap { state.subscribers.remove(forKey: $0) }
                }

                for subscriber in waiting { subscriber.end(end.outcome) }
            }
        }

        extension Async.Broadcast {

            public func subscribe() -> Subscription { subscribe(limit: limit) }

            public func subscribe(bound: Bound) -> Subscription { subscribe(limit: bound.limit) }

            private func subscribe(limit: UInt64?) -> Subscription {
                let id = _state.withLock { state -> UInt64 in
                    state.subscriber.seed += 1
                    let id = state.subscriber.seed
                    var subscriber = Subscriber(cursor: 0, limit: limit)
                    subscriber.cursor = Swift::max(state.replayed, subscriber.oldest(before: state.next.index))
                    state.subscribers.insert(key: id, value: subscriber)
                    return id
                }
                return Subscription(membership: Membership(broadcast: self, id: id))
            }

            func leave(_ id: UInt64) {
                let subscriber = _state.withLock { state in state.leave(id) }
                subscriber?.end(.finished)
            }
        }

    #endif
#endif
