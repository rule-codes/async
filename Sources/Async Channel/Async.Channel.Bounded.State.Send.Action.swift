#if Deque
    internal import Memory

    #if !hasFeature(Embedded)

        public import Async_Waiter
        internal import Ownership
        internal import Queue
        internal import Deque
        internal import Storage
        internal import Buffer
        internal import Buffer_Ring

        extension Async.Channel.Bounded.State.Send where Element: ~Copyable {
            @usableFromInline
            enum Action: ~Copyable {

                case deliverToReceiver(
                    Async.Continuation<Async.Channel<Element>.Bounded.State.Receive.Signal>.Unsafe,
                    Element,
                    sender: Async.Continuation<Async.Channel<Element>.Error?>.Unsafe
                )

                case buffered(sender: Async.Continuation<Async.Channel<Element>.Error?>.Unsafe)

                case suspended

                case rejectClosed(sender: Async.Continuation<Async.Channel<Element>.Error?>.Unsafe)

                case rejectCancelled(sender: Async.Continuation<Async.Channel<Element>.Error?>.Unsafe)
            }
        }

    #endif
#endif
