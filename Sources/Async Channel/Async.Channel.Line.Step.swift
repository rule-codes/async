#if Deque
    #if !hasFeature(Embedded)

        import Async_Waiter

        extension Async.Channel.Line where Element: ~Copyable {

            enum Step: ~Copyable {

                case element(Element, sender: Async.Continuation<Async.Channel<Element, Failure>.Refusal?>?)

                case end(Async.Channel<Element, Failure>.End)

                case wait
            }
        }

    #endif
#endif
