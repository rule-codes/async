#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel where Element: ~Copyable {
            public struct Typed<Failure: Swift::Error> {}
        }

        extension Async.Channel.Typed where Element: ~Copyable {
            public typealias Error = _TypedChannelError<Failure>
        }

    #endif
#endif
