#if Deque
    #if !hasFeature(Embedded)

        import Async_Waiter
        import Buffer
        import Buffer_Ring
        import Deque
        import Index
        import Memory
        import Ownership
        import Queue
        import Storage

        extension Async.Channel.Line where Element: ~Copyable {

            struct State: ~Copyable {

                let capacity: Index<Element>.Count?

                var kept: Deque<Buffer<Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Element>>.Ring> = Deque()

                var waiting = Async.Waiter.Queue.Unbounded<Async.Channel<Element, Failure>.Refusal?, Ownership.Slot<Element>>()

                var receiver: Async.Continuation<Wake>.Unsafe?

                var senders = 0

                var worst = Async.Channel<Element, Failure>.End.finished

                var end: Async.Channel<Element, Failure>.End?

                var isAbandoned = false

                init(capacity: Cardinal?) { self.capacity = capacity.map { Index<Element>.Count($0) } }
            }
        }

        extension Async.Channel.Line.State where Element: ~Copyable {

            typealias Line = Async.Channel<Element, Failure>.Line

            var hasPlace: Bool {
                guard receiver == nil, let capacity else { return true }
                return kept.count < capacity
            }

            var isReady: Bool { !kept.isEmpty || !waiting.isEmpty || end != nil }

            mutating func admit(_ element: inout Element?) -> Line.Admission {
                guard !isAbandoned else { return .refused(.closed) }
                guard hasPlace else { return .refused(.full) }
                if let element = element.take() { kept.push(element, to: .back) }
                return .admitted(receiver: receiver.take())
            }

            mutating func wait(
                _ entry: consuming Async.Waiter.Entry<Async.Channel<Element, Failure>.Refusal?, Ownership.Slot<Element>>
            ) -> Line.Waiting {
                guard !entry.flag.cancelled else { return .refused(.cancelled) }
                guard !isAbandoned else { return .refused(.closed) }
                guard hasPlace else {
                    waiting.enqueue(entry)
                    return .waits
                }
                kept.push(entry.metadata.take(__unchecked: ()), to: .back)
                return .admitted(receiver: receiver.take())
            }

            mutating func cancelled() -> Async.Waiter.Queue.Drain<Async.Waiter.Queue.Flagged<Async.Channel<Element, Failure>.Refusal?, Ownership.Slot<Element>>> {
                var flagged = Async.Waiter.Queue.Drain<Async.Waiter.Queue.Flagged<Async.Channel<Element, Failure>.Refusal?, Ownership.Slot<Element>>>()
                waiting.reap(into: &flagged)
                return flagged
            }

            mutating func take() -> Line.Step {
                if let element = kept.take(from: .front) {
                    guard let next = waiting.dequeue() else { return .element(element, sender: nil) }
                    kept.push(next.metadata.take(__unchecked: ()), to: .back)
                    return .element(element, sender: next.continuation)
                }
                if let next = waiting.dequeue() { return .element(next.metadata.take(__unchecked: ()), sender: next.continuation) }
                if let end { return .end(end) }
                return .wait
            }

            mutating func leave(_ end: Async.Channel<Element, Failure>.End) -> Async.Continuation<Line.Wake>.Unsafe? {
                if case .finished = worst { worst = end }
                senders -= 1
                guard senders == 0 else { return nil }
                self.end = worst
                return receiver.take()
            }

            mutating func abandon() -> Line.Left {
                isAbandoned = true
                var left = Line.Left(kept: Deque(), waiting: .init())
                swap(&left.kept, &kept)
                swap(&left.waiting, &waiting)
                return left
            }
        }

    #endif
#endif
