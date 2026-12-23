#if !hasFeature(Embedded)
    internal import Ownership

    extension Async.Shutdown.Sequence {

        public struct Iterator: AsyncIteratorProtocol {

            // SAFETY: next(isolation:) awaits the one task that takes the element before it returns, and it is mutating, so one task at a time touches the base iterator.
            let base: Ownership.Mutable<Base.AsyncIterator>.Unchecked
            var isEnded = false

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
                isEnded = true
                return nil
            }
            let base = base
            do throws(Base.Failure) {
                let element = try await Async.Shutdown.cancelling { () async throws(Base.Failure) -> Base.Element? in
                    try await base.mutable.value.next(isolation: nil)
                }
                isEnded = element == nil
                return element
            } catch {
                isEnded = true
                if error is CancellationError, Async.Shutdown.isRequested, !Task.isCancelled { return nil }
                throw error
            }
        }
    }
#endif
