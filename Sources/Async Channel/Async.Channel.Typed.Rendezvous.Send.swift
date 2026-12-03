#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel.Typed.Rendezvous where Element: ~Copyable {
            public enum Send {}
        }

    #endif
#endif
