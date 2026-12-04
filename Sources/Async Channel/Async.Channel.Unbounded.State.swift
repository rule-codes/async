#if Deque
    import Memory_Allocator_Protocol
    #if !hasFeature(Embedded)

        import Queue
        public import Deque
        public import Memory
        public import Memory_Allocator
        public import Storage
        public import Buffer
        public import Buffer_Ring

        public import Ownership
        public import Async_Waiter

        extension Async.Channel.Unbounded where Element: ~Copyable {
            @usableFromInline
            struct State: ~Copyable {
                @usableFromInline
                var buffer: Deque<Buffer<Storage::Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Element>>.Ring>

                @usableFromInline
                var waiter: Async.Continuation<Async.Channel<Element>.Unbounded.State.Receive.Signal>.Unsafe?

                @usableFromInline
                var status: Status

                @usableFromInline
                init() {
                    self.buffer = Deque()
                    self.waiter = nil
                    self.status = .open
                }
            }
        }

        extension Async.Channel.Unbounded.State where Element: ~Copyable {
            @usableFromInline
            var isClosed: Bool {
                switch status {
                case .open:
                    return false

                case .closed, .finished:
                    return true
                }
            }

            @usableFromInline
            mutating func send(_ slot: Ownership.Slot<Element>) -> Send.Action {
                switch status {
                case .open:
                    if let cont = waiter.take() {
                        let taken = slot.take(__unchecked: ())
                        return .give(cont, taken)
                    }
                    let taken = slot.take(__unchecked: ())
                    buffer.push(taken, to: .back)
                    return .keep

                case .closed, .finished:
                    return .shut
                }
            }

            @usableFromInline
            mutating func poll() -> Element? {
                buffer.take(from: .front)
            }

            @usableFromInline
            mutating func receive() -> Receive.Step {
                if let element = buffer.take(from: .front) {
                    return .val(element, receiver: nil)
                }
                if isClosed {
                    return .end(receiver: nil)
                }
                return .wait
            }

            @usableFromInline
            mutating func wait(
                _ cont: consuming Async.Continuation<Async.Channel<Element>.Unbounded.State.Receive.Signal>.Unsafe,
                flag: Async.Waiter.Flag
            ) -> Receive.Step {

                if flag.cancelled {
                    return .cancelled(receiver: cont)
                }

                precondition(
                    waiter == nil,
                    "Single-suspended-receiver invariant violated"
                )

                if let element = buffer.take(from: .front) {
                    return .val(element, receiver: cont)
                }

                if isClosed {
                    return .end(receiver: cont)
                }

                waiter = consume cont

                return .wait

            }

            @usableFromInline
            mutating func stop() -> Receive.Stop {
                if let cont = waiter.take() {
                    return .stop(cont)
                }
                return .none
            }

            @usableFromInline
            mutating func close() -> Close {
                guard status == .open else { return .none }

                status = .closed

                guard buffer.isEmpty else { return .none }

                if let cont = waiter.take() {
                    return .end(cont)
                }
                return .none
            }
        }

    #endif
#endif
