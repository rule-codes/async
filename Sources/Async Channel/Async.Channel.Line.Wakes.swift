#if Deque
    #if !hasFeature(Embedded)

        import Async_Waiter

        extension Async.Channel.Line where Element: ~Copyable {

            struct Wakes: ~Copyable {

                var receiver: Async.Continuation<Wake>.Unsafe?

                var sender: Async.Continuation<Async.Channel<Element, Failure>.Refusal?>?

                var others: [@Sendable () -> Void] = []
            }
        }

        extension Async.Channel.Line.Wakes where Element: ~Copyable {

            mutating func add(_ continuation: Async.Continuation<Async.Channel<Element, Failure>.Refusal?>) {
                guard sender != nil else {
                    sender = continuation
                    return
                }
                others.append { continuation.resume(returning: nil) }
            }

            consuming func run() {
                receiver.take()?.resume(returning: .look)
                sender?.resume(returning: nil)
                for other in others { other() }
            }
        }

    #endif
#endif
