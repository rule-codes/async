#if Waiter
    import Buffer
    import Buffer_Linear
    public import Buffer_Ring
    import Buffer_Shared
    import Memory
    import Memory_Allocator
    import Memory_Allocator_Pool
    import Memory_Pool
    public import Queue
    public import Storage
    import Store
    public import Tagged

    extension Async.Waiter {

        public enum Queue {}
    }

    extension Async.Waiter.Queue {

        public typealias Bounded<Outcome: Sendable, Metadata: ~Copyable & Sendable> =
            Queue::Queue<Async.Waiter.Entry<Outcome, Metadata>>.Bounded

        public typealias Unbounded<Outcome: Sendable, Metadata: ~Copyable & Sendable> =
            Queue::Queue<Async.Waiter.Entry<Outcome, Metadata>>

        public typealias Drain<Element: ~Copyable> = Queue::Queue<Element>
    }

    extension Async.Waiter.Queue {

        public typealias Metadata = Tagged<Async.Waiter.Queue, UInt64>
    }
#endif
