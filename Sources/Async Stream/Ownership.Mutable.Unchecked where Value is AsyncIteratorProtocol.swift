#if Clock
    public import Ownership

    extension Ownership.Mutable.Unchecked where Value: AsyncIteratorProtocol {

        public func next() async -> Value.Element? {
            do {
                return try await mutable.value.next()
            } catch {
                return nil
            }
        }
    }
#endif
