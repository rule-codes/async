#if Deque
    public import Memory_Allocator_Protocol

    #if !hasFeature(Embedded)

        public import Async_Waiter
        public import Ownership
        internal import Queue
        public import Deque
        public import Memory
        public import Memory_Allocator
        public import Storage
        public import Buffer
        public import Buffer_Ring

        extension Async.Channel.Bounded where Element: ~Copyable {
            @usableFromInline
            struct State: ~Copyable {
                @usableFromInline
                var status: Status
                @usableFromInline
                var buffer: Deque<Buffer<Storage::Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Element>>.Ring>
                @usableFromInline
                var senders: Deque<Buffer<Storage::Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Sender>>.Ring>
                @usableFromInline
                var receiver: Receiver?
                @usableFromInline
                let capacity: Index<Element>.Count

                @usableFromInline
                init(capacity: Index<Element>.Count) {
                    self.status = .open
                    self.buffer = Deque()
                    self.senders = Deque()
                    self.receiver = nil
                    self.capacity = capacity
                }
            }
        }

        extension Async.Channel.Bounded.State where Element: ~Copyable {
            @usableFromInline
            mutating func next(
                collectingCancelledInto cancelled: inout Deque<Buffer<Storage::Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Async.Continuation<Async.Channel<Element>.Error?>.Unsafe>>.Ring>?
            ) -> Sender? {

                while let sender = senders.take(from: .front) {
                    if sender.flag.isFlagged {
                        if cancelled == nil { cancelled = Deque<Buffer<Storage::Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Async.Continuation<Async.Channel<Element>.Error?>.Unsafe>>.Ring>() }
                        cancelled?.push(sender.continuation, to: .back)
                        continue
                    }
                    return sender
                }

                return nil

            }

            @usableFromInline
            mutating func send(_ slot: Ownership.Slot<Element>) -> Send.Decision {
                switch status {
                case .open:

                    if let receiver = self.receiver.take() {
                        let taken = slot.take(__unchecked: ())
                        return .deliverToReceiver(receiver.continuation, taken)
                    }

                    if buffer.count < capacity {
                        let taken = slot.take(__unchecked: ())
                        buffer.push(taken, to: .back)
                        return .buffered
                    }

                    return .suspend(flag: Async.Waiter.Flag())

                case .closed, .finished:
                    return .rejectClosed
                }
            }

            @usableFromInline
            mutating func suspend(
                flag: Async.Waiter.Flag,
                slot: Ownership.Slot<Element>,
                continuation: consuming Async.Continuation<Async.Channel<Element>.Error?>.Unsafe
            ) -> Send.Action {

                if flag.cancelled {
                    return .rejectCancelled(sender: continuation)
                }

                switch status {
                case .open:

                    if let receiver = self.receiver.take() {
                        let element = slot.take(__unchecked: ())
                        return .deliverToReceiver(receiver.continuation, element, sender: continuation)
                    }

                    if buffer.count < capacity {
                        buffer.push(slot.take(__unchecked: ()), to: .back)
                        return .buffered(sender: continuation)
                    }

                    senders.push(Sender(slot: slot, continuation: continuation, flag: flag), to: .back)
                    return .suspended

                case .closed, .finished:
                    return .rejectClosed(sender: continuation)
                }

            }

            @usableFromInline
            mutating func reap() -> Deque<Buffer<Storage::Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Async.Continuation<Async.Channel<Element>.Error?>.Unsafe>>.Ring> {
                var cancelled = Deque<Buffer<Storage::Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Async.Continuation<Async.Channel<Element>.Error?>.Unsafe>>.Ring>()
                var survivors = Deque<Buffer<Storage::Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Sender>>.Ring>()
                while let sender = senders.take(from: .front) {
                    if sender.flag.isFlagged {
                        cancelled.push(sender.continuation, to: .back)
                    } else {
                        survivors.push(sender, to: .back)
                    }
                }
                senders = survivors
                return cancelled
            }

            @usableFromInline
            mutating func receive() -> Receive.Action {
                switch status {
                case .open:
                    precondition(receiver == nil, "Single-consumer invariant violated")

                    var cancelled: Deque<Buffer<Storage::Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Async.Continuation<Async.Channel<Element>.Error?>.Unsafe>>.Ring>? = nil

                    if let element = buffer.take(from: .front) {

                        if let sender = next(collectingCancelledInto: &cancelled) {
                            buffer.push(sender.slot.take(__unchecked: ()), to: .back)
                            return .returnElement(
                                element,
                                resumeSender: sender.continuation,
                                cancelled: cancelled,
                                receiver: nil
                            )
                        }
                        return .returnElement(
                            element,
                            resumeSender: nil,
                            cancelled: cancelled,
                            receiver: nil
                        )
                    }

                    if let sender = next(collectingCancelledInto: &cancelled) {
                        return .returnElement(
                            sender.slot.take(__unchecked: ()),
                            resumeSender: sender.continuation,
                            cancelled: cancelled,
                            receiver: nil
                        )
                    }

                    return .suspend

                case .closed:
                    if let element = buffer.take(from: .front) {
                        if buffer.isEmpty {
                            status = .finished
                        }
                        return .returnElement(element, resumeSender: nil, cancelled: nil, receiver: nil)
                    }
                    status = .finished
                    return .returnNil(receiver: nil)

                case .finished:
                    return .returnNil(receiver: nil)
                }
            }

            @usableFromInline
            mutating func suspend(
                flag: Async.Waiter.Flag,
                continuation: consuming Async.Continuation<Async.Channel<Element>.Bounded.State.Receive.Signal>.Unsafe
            ) -> Receive.Action {

                if flag.cancelled {
                    return .rejectCancelled(receiver: continuation)
                }

                switch status {
                case .open:
                    precondition(receiver == nil, "Single-consumer invariant violated")

                    var cancelled: Deque<Buffer<Storage::Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Async.Continuation<Async.Channel<Element>.Error?>.Unsafe>>.Ring>? = nil

                    if let element = buffer.take(from: .front) {
                        if let sender = next(collectingCancelledInto: &cancelled) {
                            buffer.push(sender.slot.take(__unchecked: ()), to: .back)
                            return .returnElement(
                                element,
                                resumeSender: sender.continuation,
                                cancelled: cancelled,
                                receiver: continuation
                            )
                        }
                        return .returnElement(
                            element,
                            resumeSender: nil,
                            cancelled: cancelled,
                            receiver: continuation
                        )
                    }

                    if let sender = next(collectingCancelledInto: &cancelled) {
                        return .returnElement(
                            sender.slot.take(__unchecked: ()),
                            resumeSender: sender.continuation,
                            cancelled: cancelled,
                            receiver: continuation
                        )
                    }

                    receiver = Receiver(continuation: continuation)
                    return .suspend

                case .closed:
                    if let element = buffer.take(from: .front) {
                        if buffer.isEmpty {
                            status = .finished
                        }
                        return .returnElement(
                            element,
                            resumeSender: nil,
                            cancelled: nil,
                            receiver: continuation
                        )
                    }
                    status = .finished
                    return .returnNil(receiver: continuation)

                case .finished:
                    return .returnNil(receiver: continuation)
                }

            }

            @usableFromInline
            mutating func cancel() -> Receive.Cancel {
                switch status {
                case .open:
                    if let receiver = self.receiver.take() {
                        return .resumeWithCancellation(receiver.continuation)
                    }
                    return .none

                case .closed, .finished:
                    return .none
                }
            }

            @usableFromInline
            mutating func close() -> Close {
                switch status {
                case .open:

                    var sendersToCancel = Deque<Buffer<Storage::Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Async.Continuation<Async.Channel<Element>.Error?>.Unsafe>>.Ring>()
                    while let sender = senders.take(from: .front) {
                        sendersToCancel.push(sender.continuation, to: .back)
                    }

                    if buffer.isEmpty {
                        if let receiver = self.receiver.take() {
                            status = .finished
                            return Close(
                                receiverToResume: receiver.continuation,
                                sendersToCancel: sendersToCancel
                            )
                        }
                        status = .finished
                    } else {
                        status = .closed
                    }
                    return Close(receiverToResume: nil, sendersToCancel: sendersToCancel)

                case .closed, .finished:
                    return Close(
                        receiverToResume: nil,
                        sendersToCancel: Deque<Buffer<Storage::Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Async.Continuation<Async.Channel<Element>.Error?>.Unsafe>>.Ring>()
                    )
                }
            }

            @usableFromInline
            var isClosed: Bool {
                switch status {
                case .open:
                    return false

                case .closed, .finished:
                    return true
                }
            }
        }

    #endif
#endif
