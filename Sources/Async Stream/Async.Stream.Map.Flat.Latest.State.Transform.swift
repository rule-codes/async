#if Clock
    public import Async
    internal import Buffer
    import Buffer_Linear
    internal import Buffer_Ring
    import Memory
    import Ownership
    import Buffer_Sharing
    internal import Standard_Library_Extensions
    import Storage
    import Store

    extension Async.Stream.Map.Flat.Latest.State {
        @usableFromInline
        enum Transform: Sendable {
            case sync(@Sendable (Element) -> Async.Stream<U>)
            case async(@Sendable (Element) async -> Async.Stream<U>)
        }
    }
#endif
