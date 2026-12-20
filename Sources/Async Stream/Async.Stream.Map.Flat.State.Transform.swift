#if Clock
    public import Async
    import Ownership

    extension Async.Stream.Map.Flat.State {
        @usableFromInline
        enum Transform: Sendable {
            case sync(@Sendable (Element) -> Async.Stream<U>)
            case async(@Sendable (Element) async -> Async.Stream<U>)
        }
    }
#endif
