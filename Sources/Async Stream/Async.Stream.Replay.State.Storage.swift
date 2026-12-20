#if Clock
    import Async
    internal import Buffer
    internal import Buffer_Ring
    internal import Cardinal
    internal import Memory
    internal import Storage

    extension Async.Stream.Replay.State {
        struct Storage: ~Copyable {
            var ring: Ring
            var subscriptions: [Async.Stream<Element>.Replay.Subscription] = []
            var finished: Bool = false

            init(ring: consuming Ring) {
                self.ring = ring
            }
        }
    }

    extension Async.Stream.Replay.State.Storage {
        typealias Ring = Buffer::Buffer<Storage::Storage<Memory.Allocator<Memory.Heap>>.Contiguous<Element>>.Ring.Bounded
    }
#endif
