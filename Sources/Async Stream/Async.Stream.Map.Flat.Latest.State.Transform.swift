#if Clock
    public import Async
    internal import Buffer
    import Buffer_Linear
    internal import Buffer_Ring
    import Memory
    import Memory_Allocator
    import Memory_Allocator_Pool
    import Memory_Pool
    import Ownership
    import Buffer_Shared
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
