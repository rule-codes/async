#if !hasFeature(Embedded)
    internal import Ownership

    extension Async.Shutdown.Sequence.Relay {

        final class Owner {
            let relay = Async.Shutdown.Sequence<Base>.Relay()
            let shutdown: Async.Shutdown
            let priority: TaskPriority
            let number: Swift::Int

            init(following shutdown: Async.Shutdown, at priority: TaskPriority, reading base: Ownership.Mutable<Base.AsyncIterator>.Unchecked) {
                self.shutdown = shutdown
                self.priority = priority
                self.number = shutdown.issue()
                relay.start(base)
                shutdown.add({ [relay] in relay.request() }, as: number)
            }

            deinit {
                shutdown.withdraw(number)
                relay.stop()
            }
        }
    }
#endif
