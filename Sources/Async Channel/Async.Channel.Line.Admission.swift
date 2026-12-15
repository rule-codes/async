#if Deque
    #if !hasFeature(Embedded)

        import Async_Waiter

        extension Async.Channel.Line where Element: ~Copyable {

            enum Admission: ~Copyable {

                case admitted(receiver: Async.Continuation<Wake>.Unsafe?)

                case refused(Async.Channel<Element, Failure>.Refusal)
            }
        }

    #endif
#endif
