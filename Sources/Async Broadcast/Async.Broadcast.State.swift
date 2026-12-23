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

                var buffer: Buffer::Buffer<Storage<Memory.Allocator<Memory.Heap>>.Contiguous<(index: UInt64, element: Element)>>.Ring = .init(minimumCapacity: 1)

                var next: Next.Index = .init()

                var subscribers: Dictionary<UInt64, Subscriber>.Ordered = .init()

                var subscriber: Subscriber.ID = .init()

                var reads = 0

                var end: End?

                init(replay: UInt64) {
                    self.replay = replay
                }
            }
        }

        extension Async.Broadcast.State {

            var held: UInt64 { UInt64(Int(clamping: buffer.count)) }

            var replayed: UInt64 { next.index - Swift::min(next.index, replay) }

            var first: UInt64 { next.index - held }

            static func slot(_ offset: UInt64) -> Index<(index: UInt64, element: Element)> {
                Index(_unchecked: Ordinal(UInt(offset)))
            }

            mutating func release(below floor: UInt64) {
                let kept = next.index - floor
                while held > kept {
                    _ = buffer.pop(from: .front)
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
            ) -> CheckedContinuation<Async.Broadcast<Element, Failure>.Next.Outcome, Never>? {
                guard let subscriber = subscribers.remove(forKey: id) else { return nil }
                release()
                return subscriber.continuation
            }

            mutating func cancel(
                subscriber subscriberID: UInt64,
                token: UInt64
            ) -> CheckedContinuation<Async.Broadcast<Element, Failure>.Next.Outcome, Never>? {
                let cleared = subscribers.modify(forKey: subscriberID) {
                    subscriber -> CheckedContinuation<Async.Broadcast<Element, Failure>.Next.Outcome, Never>? in

                    guard subscriber.wait.token == token,
                        let cont = subscriber.continuation
                    else { return nil }

                    subscriber.continuation = nil

                    return cont
                }

                return cleared.flatMap { $0 }
            }
        }

    #endif
#endif
