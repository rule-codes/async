#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel.Unbounded where Element: ~Copyable {
            public struct Take: ~Copyable, Sendable {
                @usableFromInline
                var channel: Async.Channel<Element>.Unbounded

                @usableFromInline
                init(channel: consuming Async.Channel<Element>.Unbounded) {
                    self.channel = channel
                }

            }
        }

        extension Async.Channel.Unbounded.Take where Element: ~Copyable {
            public consuming func ends() -> Async.Channel<Element>.Unbounded.Ends {
                let storage = channel.storage
                let receiver = consume channel.receiver
                return Async.Channel<Element>.Unbounded.Ends(storage: storage, receiver: receiver)
            }
        }

    #endif
#endif
