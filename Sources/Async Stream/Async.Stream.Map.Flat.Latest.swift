#if Clock
    public import Async
    internal import Buffer
    import Buffer_Linear
    internal import Buffer_Ring
    import Memory
    import Buffer_Sharing
    internal import Standard_Library_Extensions
    import Storage
    import Store

    extension Async.Stream.Map.Flat {
        public enum Latest {}
    }

#endif
