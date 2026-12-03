@_exported public import Async_Primitive

#if !hasFeature(Embedded) && !canImport(Darwin) && canImport(Synchronization)
    @_exported public import Synchronization
#endif
