#if Deque
    #if !hasFeature(Embedded)

        import Async_Waiter

        extension Async.Channel.Line where Element: ~Copyable {

            enum Waiting: ~Copyable, Sendable {

                case admitted(receiver: Async.Continuation<Wake>.Unsafe?)

                case refused(Async.Channel<Element, Failure>.Refusal)

                case waits
            }
        }

    #endif
#endif
