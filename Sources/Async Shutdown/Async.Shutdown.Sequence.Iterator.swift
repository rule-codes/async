#if !hasFeature(Embedded)
    internal import Ownership

    extension Async.Shutdown.Sequence {

        public struct Iterator: AsyncIteratorProtocol {

            // SAFETY: next(isolation:) is mutating and one task at a time touches the base iterator: it returns after that task answered, or ends the sequence and never touches the base again.
            let base: Ownership.Mutable<Base.AsyncIterator>.Unchecked
            var isEnded = false
            var owner: Async.Shutdown.Sequence<Base>.Relay.Owner?

            init(_ base: Base.AsyncIterator) {
                self.base = Ownership.Mutable<Base.AsyncIterator>.Unchecked(base)
            }
        }
    }

    extension Async.Shutdown.Sequence.Iterator {

        public mutating func next() async throws(Base.Failure) -> Base.Element? {
            try await next(isolation: #isolation)
        }

        public mutating func next(
            isolation actor: isolated (any Actor)?
        ) async throws(Base.Failure) -> Base.Element? {
            guard !isEnded, !Async.Shutdown.isRequested else {
                end()
                return nil
            }
            guard let shutdown = Async.Shutdown.current else {
                owner = nil
                do throws(Base.Failure) {
                    let element = try await base.mutable.value.next(isolation: actor)
                    if element == nil { end() }
                    return element
                } catch {
                    end()
                    throw error
                }
            }
            let priority = Task.currentPriority
            let owner: Async.Shutdown.Sequence<Base>.Relay.Owner
            if let held = self.owner, held.shutdown === shutdown, held.priority == priority {
                owner = held
            } else {
                self.owner = nil
                owner = .init(following: shutdown, at: priority, reading: base)
                self.owner = owner
            }
            switch await owner.relay.element() {
            case .success(let element):
                if element == nil { end() } else if owner.relay.isCancelled { self.owner = nil }
                return element

            case .failure(let error):
                end()
                throw error
            }
        }

        private mutating func end() {
            isEnded = true
            owner = nil
        }
    }
#endif
