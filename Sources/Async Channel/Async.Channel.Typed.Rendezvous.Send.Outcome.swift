#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel.Typed.Rendezvous.Send where Element: ~Copyable {
            public enum Outcome: ~Copyable {
                case sent

                case rejected(Element, Async.Channel<Element>.Typed<Failure>.Error)
            }
        }

    #endif
#endif
