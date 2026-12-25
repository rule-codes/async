#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel where Element: ~Copyable {

            @frozen
            public struct Ends: ~Copyable, Sendable {

                public var sender: Sender

                public var receiver: Receiver

                @inlinable
                init(_ line: Line) {
                    sender = Sender(line)
                    receiver = Receiver(line)
                }
            }
        }

    #endif
#endif
