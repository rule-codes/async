#if Deque
    #if !hasFeature(Embedded)

        public import Async_Waiter
        public import Synchronization

        extension Async.Channel.Line where Element: ~Copyable {

            @usableFromInline
            struct Request: Sendable {

                @usableFromInline
                let continuation: Async.Continuation<Delivery>

                @usableFromInline
                let asker: Asker

                @inlinable
                init(continuation: Async.Continuation<Delivery>, asker: Asker) {
                    self.continuation = continuation
                    self.asker = asker
                }
            }
        }

        extension Async.Channel.Line.Request where Element: ~Copyable {

            @inlinable
            var isCancelled: Bool { asker.isCancelled.load(ordering: .relaxed) }
        }

    #endif
#endif
