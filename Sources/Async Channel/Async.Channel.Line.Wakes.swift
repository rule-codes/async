#if Deque
    #if !hasFeature(Embedded)

        public import Async_Waiter

        extension Async.Channel.Line where Element: ~Copyable {

            @usableFromInline
            struct Wakes: ~Copyable, Sendable {

                @usableFromInline
                var receiver: Async.Continuation<Wake>.Unsafe?

                @usableFromInline
                var sender: Async.Continuation<Async.Channel<Element, Failure>.Refusal?>?

                @usableFromInline
                var asker: (continuation: Async.Continuation<Delivery>, delivery: Delivery)?

                @usableFromInline
                var others: [@Sendable () -> Void] = []

                @inlinable
                init() {}
            }
        }

        extension Async.Channel.Line.Wakes where Element: ~Copyable {

            @inlinable
            mutating func add(_ continuation: Async.Continuation<Async.Channel<Element, Failure>.Refusal?>) {
                guard sender != nil else {
                    sender = continuation
                    return
                }
                others.append { continuation.resume(returning: nil) }
            }

            @inlinable
            mutating func add(
                _ asker: Async.Continuation<Async.Channel<Element, Failure>.Line.Delivery>,
                _ delivery: Async.Channel<Element, Failure>.Line.Delivery
            ) {
                guard self.asker != nil else {
                    self.asker = (asker, delivery)
                    return
                }
                others.append { asker.resume(returning: delivery) }
            }

            @inlinable
            consuming func run() {
                receiver.take()?.resume(returning: .look)
                sender?.resume(returning: nil)
                if let asker { asker.continuation.resume(returning: asker.delivery) }
                for other in others { other() }
            }
        }

    #endif
#endif
