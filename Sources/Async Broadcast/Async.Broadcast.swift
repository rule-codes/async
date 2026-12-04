#if Dictionary
    #if !hasFeature(Embedded)

        import Dictionary
        import Dictionary_Ordered
        import Hash_Indexed_Primitive
        import Queue
        import Deque
        import Buffer
        import Buffer_Linear
        import Buffer_Ring
        import Memory_Allocator_Pool
        import Memory_Pool
        import Memory_Allocator
        import Memory
        import Buffer_Shared
        import Storage
        import Store
        import Index
        import Synchronization

        extension Async {

            public final class Broadcast<Element: Sendable>: Sendable {
                let _state: Async.Mutex<State>
                private let buffer: Buffer
                private let onLoss: (@Sendable (Loss) -> Void)?

                public init(bufferCapacity: Cardinal = 64, onLoss: (@Sendable (Loss) -> Void)? = nil) {
                    precondition(
                        bufferCapacity > .zero,
                        "Broadcast buffer capacity must be greater than zero"
                    )
                    self.buffer = Buffer(limit: .init(bufferCapacity))
                    self._state = Async.Mutex(State())
                    self.onLoss = onLoss
                }

            }
        }

        extension Async.Broadcast {
            @_disfavoredOverload
            @available(*, deprecated, message: "rewrite: Broadcast.init(bufferCapacity: Cardinal(UInt(clamping: $0)))")
            public convenience init(bufferCapacity: some BinaryInteger) {
                self.init(bufferCapacity: Cardinal(UInt(clamping: bufferCapacity)))
            }

            @_disfavoredOverload
            @available(*, deprecated, message: "rewrite: Broadcast.init(bufferCapacity: Cardinal(UInt(clamping: $0)), onLoss: $1)")
            public convenience init(bufferCapacity: some BinaryInteger, onLoss: (@Sendable (Loss) -> Void)?) {
                self.init(bufferCapacity: Cardinal(UInt(clamping: bufferCapacity)), onLoss: onLoss)
            }
        }

        extension Async.Broadcast {

            public func send(_ element: sending Element) {
                let bufferLimit = buffer.limit
                let (continuationsToResume, lossEvents):
                    (
                        [(CheckedContinuation<Next.Outcome, Never>, Element)], [Loss]
                    ) = _state.withLock { state in
                        guard state.is == .active else { return ([], []) }

                        let index = state.next.index
                        state.next.index += 1

                        state.buffer.push.back((index, element))

                        var droppedThroughIndex: UInt64? = nil
                        while state.buffer.count > bufferLimit {
                            droppedThroughIndex = state.buffer.pop.front().index
                        }

                        var lossEvents: [Loss] = []
                        if let droppedThroughIndex {
                            let floor = droppedThroughIndex + 1
                            var laggingIds: [UInt64] = []
                            state.subscribers.forEach { id, subscriber in
                                if subscriber.cursor < floor {
                                    laggingIds.append(id)
                                }
                            }
                            for id in laggingIds {
                                _ = state.subscribers.withMutableValue(forKey: id) { subscriber in
                                    let droppedCount = Cardinal(UInt(floor - subscriber.cursor))
                                    lossEvents.append(
                                        Loss(
                                            subscriberID: id,
                                            droppedCount: droppedCount,
                                            resumingAtIndex: floor,
                                            reason: .capacityLimit
                                        )
                                    )
                                    subscriber.cursor = floor
                                }
                            }
                        }

                        var toResume: [(CheckedContinuation<Next.Outcome, Never>, Element)] = []
                        var wakeIds: [UInt64] = []
                        state.subscribers.forEach { id, subscriber in
                            if subscriber.cursor == index, subscriber.continuation != nil {
                                wakeIds.append(id)
                            }
                        }

                        for id in wakeIds {
                            _ = state.subscribers.withMutableValue(forKey: id) { subscriber in
                                if let cont = subscriber.continuation {
                                    subscriber.cursor = index + 1
                                    subscriber.continuation = nil
                                    toResume.append((cont, element))
                                }
                            }
                        }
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

            public func finish() {
                let continuationsToResume: [CheckedContinuation<Next.Outcome, Never>] = _state.withLock { state in
                    state.is = .finished

                    var toResume: [CheckedContinuation<Next.Outcome, Never>] = []
                    var finishIds: [UInt64] = []
                    state.subscribers.forEach { id, subscriber in
                        if subscriber.continuation != nil {
                            if subscriber.cursor >= state.next.index {
                                finishIds.append(id)
                            }
                        }
                    }

                    for id in finishIds {
                        _ = state.subscribers.withMutableValue(forKey: id) { subscriber in
                            if let cont = subscriber.continuation {
                                subscriber.continuation = nil
                                toResume.append(cont)
                            }
                        }
                    }
                    return toResume
                }

                for continuation in continuationsToResume {
                    continuation.resume(returning: .finished)
                }
            }

            public var isFinished: Bool {
                _state.withLock { $0.is == .finished }
            }
        }

        extension Async.Broadcast {

            public func subscribe() -> Subscription {
                let id = _state.withLock { state -> UInt64 in
                    state.subscriber.seed += 1
                    let id = state.subscriber.seed
                    let cursor = state.next.index
                    state.subscribers.insert(
                        key: id,
                        value: Subscriber(cursor: cursor, continuation: nil)
                    )
                    return id
                }
                return Subscription(broadcast: self, id: id)
            }

        }

    #endif
#endif
