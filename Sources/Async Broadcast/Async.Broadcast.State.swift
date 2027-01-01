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

        extension Async.Broadcast {

            struct State: ~Copyable {

                let replay: UInt64

                var buffer: Buffer::Buffer<Storage<Memory.Allocator<Memory.Heap>>.Contiguous<(index: UInt64, element: Element)>>.Ring = .init(minimumCapacity: .init(clamping: 1))

                var first: UInt64 = 0

                var next: Next.Index = .init()

                var subscribers: Dictionary<UInt64, Subscriber>.Ordered = .init()

                var subscriber: Subscriber.ID = .init()

                var reads = 0

                var issued: UInt64 = 0

                var later: [(id: UInt64, wait: Wait)] = []

                var behind = 0

                var end: End?

                init(replay: UInt64) {
                    self.replay = replay
                }
            }
        }

        extension Async.Broadcast.State {

            var replayed: UInt64 {
                let end = next.index
                guard replay < end else { return 0 }
                return end - replay
            }

            static func slot(_ offset: UInt64) -> Index<(index: UInt64, element: Element)> {
                Index(_unchecked: Ordinal(UInt(offset)))
            }

            func element(at index: UInt64) -> Element? {
                let first = first
                guard index >= first, index < next.index else { return nil }
                return buffer[Self.slot(index - first)].element
            }

            mutating func release(below floor: UInt64) {
                while first < floor {
                    _ = buffer.pop(from: .front)
                    first += 1
                }
            }

            mutating func release() {
                var floor = replayed
                subscribers.forEach { _, subscriber in
                    floor = Swift::min(floor, subscriber.cursor)
                }
                reads = 0
                release(below: floor)
            }

            mutating func read() {
                reads += 1
                if reads >= Int(clamping: subscribers.count) { release() }
            }

            mutating func leave(
                _ id: UInt64
            ) -> [Async.Broadcast<Element, Failure>.Wait] {
                guard let subscriber = subscribers.remove(forKey: id) else { return [] }
                release()
                guard let wait = subscriber.wait else { return [] }
                let others = later.filter { $0.id == id }.map(\.wait)
                drop { $0.id == id }
                return [wait] + others
            }

            mutating func wake(_ id: UInt64, into woken: inout [Async.Broadcast<Element, Failure>.Wait]) {
                let end = next.index
                _ = subscribers.modify(forKey: id) { subscriber in
                    subscriber.cursor = end
                    if let wait = subscriber.wait { woken.append(wait) }
                    subscriber.wait = nil
                }
                if behind > 0 { advance(id) }
            }

            mutating func queue(_ wait: Async.Broadcast<Element, Failure>.Wait, for id: UInt64) {
                later.append((id, wait))
                behind = later.count
            }

            mutating func advance(_ id: UInt64) {
                guard let following = later.first(where: { $0.id == id })?.wait else { return }
                drop { $0.wait.token == following.token }
                _ = subscribers.modify(forKey: id) { $0.wait = following }
            }

            mutating func drop(where isDropped: ((id: UInt64, wait: Async.Broadcast<Element, Failure>.Wait)) -> Bool) {
                later.removeAll(where: isDropped)
                behind = later.count
            }

            var isSpent: Bool { first == next.index && end == nil }

            mutating func next(
                for id: UInt64,
                orAdd wait: Async.Broadcast<Element, Failure>.Wait? = nil
            ) -> Async.Broadcast<Element, Failure>.Next.Outcome? {
                let last = next.index
                let isOpen = end == nil
                var isBehind = false
                let read = subscribers.modify(forKey: id) { subscriber -> UInt64 in
                    let cursor = subscriber.cursor
                    if cursor < last {
                        subscriber.cursor = cursor + 1
                    } else if isOpen, subscriber.wait == nil {
                        subscriber.wait = wait
                    } else {
                        isBehind = isOpen
                    }
                    return cursor
                }
                guard let read else { return .finished }
                if isBehind, let wait { queue(wait, for: id) }
                if let element = element(at: read) {
                    self.read()
                    return .element(element)
                }
                guard let end else { return nil }
                _ = leave(id)
                return end.outcome
            }

            mutating func issue() -> UInt64 {
                issued += 1
                return issued
            }

            mutating func cancel(subscriber id: UInt64, token: UInt64) -> Async.Broadcast<Element, Failure>.Wait? {
                let first = subscribers.modify(forKey: id) { subscriber -> Async.Broadcast<Element, Failure>.Wait? in
                    guard let wait = subscriber.wait, wait.token == token else { return nil }
                    subscriber.wait = nil
                    return wait
                }.flatMap { $0 }
                if let first {
                    advance(id)
                    return first
                }
                let cancelled = later.first { $0.wait.token == token }?.wait
                drop { $0.wait.token == token }
                return cancelled
            }
        }

    #endif
#endif
