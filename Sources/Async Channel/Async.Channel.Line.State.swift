#if Deque
    #if !hasFeature(Embedded)

        public import Async_Waiter
        public import Buffer
        public import Buffer_Ring
        public import Deque
        public import Memory
        public import Ownership
        public import Queue
        public import Storage

        extension Async.Channel.Line where Element: ~Copyable {

            @usableFromInline
            struct State: ~Copyable {

                @usableFromInline
                let limit: Limit

                @usableFromInline
                let isMeasured: Bool

                @usableFromInline
                var kept: Deque<Buffer<Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Element>>.Ring> = Deque()

                @usableFromInline
                var sizes: Deque<Buffer<Storage<Memory.Allocator<Memory.Heap>>.Contiguous<UInt>>.Ring>?

                @usableFromInline
                var held: UInt = 0

                @usableFromInline
                var isStopped = false

                @usableFromInline
                var waiting = Async.Waiter.Queue.Unbounded<Async.Channel<Element, Failure>.Refusal?, Parcel>()

                @usableFromInline
                var receiver: Async.Continuation<Wake>.Unsafe?

                @usableFromInline
                var askers: Async.Waiter.Queue.Unbounded<Delivery, Ownership.Slot<Element>>?

                @usableFromInline
                var watches: [Async.Channel<Element, Failure>.Watch] = []

                @usableFromInline
                var senders = 0

                @usableFromInline
                var worst = Async.Channel<Element, Failure>.End.finished

                @usableFromInline
                var end: Async.Channel<Element, Failure>.End?

                @usableFromInline
                var isAbandoned = false

                @inlinable
                init(limit: Limit, isMeasured: Bool) {
                    self.limit = limit
                    self.isMeasured = isMeasured
                    if isMeasured { self.sizes = Deque() }
                }
            }
        }

        extension Async.Channel.Line.State where Element: ~Copyable {

            @usableFromInline
            typealias Line = Async.Channel<Element, Failure>.Line

            @inlinable
            var isAwaited: Bool {
                mutating get {
                    if receiver != nil { return true }
                    return askers?.isEmpty == false
                }
            }

            @inlinable
            var hasPlace: Bool {
                mutating get {
                    guard !isAwaited else { return true }
                    switch limit {
                    case .none: return true
                    case .count(let capacity): return held < UInt(capacity)
                    case .marks: return !isStopped
                    }
                }
            }

            @inlinable
            var hasRoom: Bool {
                mutating get { hasPlace && waiting.isEmpty }
            }

            @usableFromInline
            var isReady: Bool { !kept.isEmpty || !waiting.isEmpty || end != nil }

            @inlinable
            mutating func admit(_ element: inout Element?, size: UInt) -> Line.Admission {
                guard !isAbandoned else { return .refused(.closed) }
                guard hasPlace else { return .refused(.full) }
                var wakes = Line.Wakes()
                if let element = element.take() { keep(element, size: size, &wakes) }
                return .admitted(wakes)
            }

            @inlinable
            mutating func force(_ element: inout Element?, size: UInt, _ wakes: inout Line.Wakes) -> Bool? {
                guard !isAbandoned else { return nil }
                if let element = element.take() { keep(element, size: size, &wakes) }
                return hasRoom
            }

            @inlinable
            mutating func wait(
                _ entry: consuming Async.Waiter.Entry<Async.Channel<Element, Failure>.Refusal?, Line.Parcel>
            ) -> Line.Waiting {
                guard !entry.flag.cancelled else { return .refused(.cancelled) }
                guard !isAbandoned else { return .refused(.closed) }
                guard hasPlace else {
                    waiting.enqueue(entry)
                    return .waits
                }
                var wakes = Line.Wakes()
                keep(entry.metadata.slot.take(__unchecked: ()), size: entry.metadata.size, &wakes)
                return .admitted(wakes)
            }

            @inlinable
            mutating func keep(_ element: consuming Element, size: UInt, _ wakes: inout Line.Wakes) {
                while let asker = askers?.dequeue() {
                    let continuation = asker.continuation
                    guard !asker.flag.cancelled else {
                        wakes.others.append { continuation.resume(returning: .cancelled) }
                        continue
                    }
                    // SAFETY: the element was never shared; it goes to one receiver and is not touched here again.
                    nonisolated(unsafe) let handed = element
                    unsafe asker.metadata.store(__unchecked: handed)
                    wakes.others.append { continuation.resume(returning: .element) }
                    return
                }
                kept.push(element, to: .back)
                sizes?.push(size, to: .back)
                held += isMeasured ? size : 1
                if case .marks(let marks) = limit, held > UInt(marks.high) { isStopped = true }
                wakes.receiver = receiver.take()
            }

            @inlinable
            mutating func release() {
                held -= sizes?.take(from: .front) ?? 1
                if case .marks(let marks) = limit, held < UInt(marks.low) || kept.isEmpty { isStopped = false }
            }

            @inlinable
            mutating func cancelled() -> Async.Waiter.Queue.Drain<Async.Waiter.Queue.Flagged<Async.Channel<Element, Failure>.Refusal?, Line.Parcel>> {
                var flagged = Async.Waiter.Queue.Drain<Async.Waiter.Queue.Flagged<Async.Channel<Element, Failure>.Refusal?, Line.Parcel>>()
                waiting.reap(into: &flagged)
                return flagged
            }

            @inlinable
            mutating func withdrawn() -> Async.Waiter.Queue.Drain<Async.Waiter.Queue.Flagged<Line.Delivery, Ownership.Slot<Element>>> {
                var flagged = Async.Waiter.Queue.Drain<Async.Waiter.Queue.Flagged<Line.Delivery, Ownership.Slot<Element>>>()
                askers?.reap(into: &flagged)
                return flagged
            }

            @inlinable
            mutating func take() -> Line.Step {
                if let element = kept.take(from: .front) {
                    release()
                    var wakes = Line.Wakes()
                    while hasPlace, let next = waiting.dequeue() {
                        keep(next.metadata.slot.take(__unchecked: ()), size: next.metadata.size, &wakes)
                        wakes.add(next.continuation)
                    }
                    signal(&wakes)
                    return .element(element, wakes)
                }
                if let next = waiting.dequeue() {
                    var wakes = Line.Wakes()
                    wakes.add(next.continuation)
                    return .element(next.metadata.slot.take(__unchecked: ()), wakes)
                }
                if let end { return .end(end) }
                return .wait
            }

            @inlinable
            mutating func ask(
                _ entry: consuming Async.Waiter.Entry<Line.Delivery, Ownership.Slot<Element>>
            ) -> Line.Asking {
                guard !entry.flag.cancelled else { return .done(.cancelled, Line.Wakes()) }
                switch take() {
                case .element(let element, let wakes):
                    // SAFETY: the line gave the element up; it goes to this receiver alone.
                    nonisolated(unsafe) let handed = element
                    unsafe entry.metadata.store(__unchecked: handed)
                    return .done(.element, wakes)

                case .end(let end): return .done(.end(end), Line.Wakes())

                case .wait:
                    if askers == nil { askers = .init() }
                    askers?.enqueue(entry)
                    var wakes = Line.Wakes()
                    signal(&wakes)
                    return .waits(wakes)
                }
            }

            @inlinable
            mutating func signal(_ wakes: inout Line.Wakes) {
                guard !watches.isEmpty, hasRoom else { return }
                notify(.free, &wakes)
            }

            @inlinable
            mutating func notify(_ room: Async.Channel<Element, Failure>.Room, _ wakes: inout Line.Wakes) {
                for watch in watches {
                    wakes.others.append { watch.fire(room) }
                }
                watches = []
            }

            @inlinable
            mutating func watch(_ watch: Async.Channel<Element, Failure>.Watch) -> Async.Channel<Element, Failure>.Room? {
                guard !isAbandoned, end == nil else { return .closed }
                guard !hasRoom else { return .free }
                watches.removeAll { $0.isSpent }
                watches.append(watch)
                return nil
            }

            @inlinable
            mutating func leave(_ end: Async.Channel<Element, Failure>.End) -> Line.Wakes {
                var wakes = Line.Wakes()
                if case .finished = worst { worst = end }
                senders -= 1
                guard senders == 0 else { return wakes }
                self.end = worst
                wakes.receiver = receiver.take()
                let last: Async.Channel<Element, Failure>.End = worst
                while let asker = askers?.dequeue() {
                    let continuation = asker.continuation
                    let delivery: Line.Delivery = asker.flag.cancelled ? .cancelled : .end(last)
                    wakes.others.append { continuation.resume(returning: delivery) }
                }
                notify(.closed, &wakes)
                return wakes
            }

            @inlinable
            mutating func abandon() -> Line.Left {
                isAbandoned = true
                var left = Line.Left(kept: Deque(), waiting: .init(), watches: [])
                swap(&left.kept, &kept)
                swap(&left.waiting, &waiting)
                swap(&left.watches, &watches)
                return left
            }
        }

    #endif
#endif
