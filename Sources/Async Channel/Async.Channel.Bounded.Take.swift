#if Deque
    #if !hasFeature(Embedded)

        extension Async.Channel.Bounded where Element: ~Copyable {
            public struct Take: ~Copyable, Sendable {
                @usableFromInline
                var channel: Async.Channel<Element>.Bounded

                @usableFromInline
                init(channel: consuming Async.Channel<Element>.Bounded) {
                    self.channel = channel
                }

            }
        }

        extension Async.Channel.Bounded.Take where Element: ~Copyable {
            public consuming func ends() -> Async.Channel<Element>.Bounded.Ends {
                let sender = channel.sender
                let receiver = consume channel.receiver
                return Async.Channel<Element>.Bounded.Ends(sender: sender, receiver: receiver)
            }
        }

    #endif
#endif
