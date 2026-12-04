@_exported public import Async

#if !hasFeature(Embedded) && !canImport(Darwin) && canImport(Synchronization)
    @_exported public import Synchronization
#endif
