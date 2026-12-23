#if Deque
    #if !hasFeature(Embedded)

        import Lock

        extension Async.Channel where Element: ~Copyable {

            public final class Watch: Sendable {

                // SAFETY: withdraw is synchronous and races the line's call from any thread; taking the closure under the lock decides who has it.
                let call: Lock<(@Sendable (Room) -> Void)?>

                init(_ call: @escaping @Sendable (Room) -> Void) { self.call = Lock(call) }
            }
        }

        extension Async.Channel.Watch where Element: ~Copyable {

            var isSpent: Bool { call.withLock { $0 == nil } }

            @discardableResult
            public func withdraw() -> Bool {
                let withdrawn = call.withLock { $0.take() }
                return withdrawn != nil
            }

            func fire(_ room: Async.Channel<Element, Failure>.Room) {
                let due = call.withLock { $0.take() }
                due?(room)
            }
        }

    #endif
#endif
