#if Clock
    public import Async
    public import Async_Semaphore
    internal import Buffer
    import Buffer
    import Buffer_Linear_Bounded_Primitive
    import Buffer_Linear_Primitive
    internal import Buffer_Ring_Bounded_Primitive
    public import Buffer_Ring_Primitive
    import Memory
    internal import Memory
    import Memory_Allocator
    internal import Memory_Allocator
    import Memory_Allocator_Pool
    public import Memory_Allocator_Protocol
    import Memory_Pool
    public import Ownership
    import Ownership_Shared_Primitive
    public import Storage
    import Store

    extension Async.Stream.Transducer {

        @usableFromInline
        actor Run {
            @usableFromInline
            let box: Async.Stream<Element>.Iterator.Box<Async.Stream<Element>.Iterator>

            @usableFromInline
            let turn = Async.Semaphore(capacity: 1)

            @usableFromInline
            let transducer: Async.Stream<Element>.Transducer<Output, State>

            @usableFromInline
            var state: State

            @usableFromInline
            var queue: Queue<Output> = .init()

            @usableFromInline
            var upstreamDone: Bool = false

            @inlinable
            package init(
                upstream: Async.Stream<Element>,
                transducer: Async.Stream<Element>.Transducer<Output, State>
            ) {
                self.box = Async.Stream<Element>.Iterator.Box(upstream.makeAsyncIterator())
                self.transducer = transducer
                self.state = transducer.initial()
            }
        }
    }

    extension Async.Stream.Transducer.Run {
        @inlinable
        package func next() async -> Output? {
            do throws(Async.Semaphore.Error) {
                try await turn.wait()
            } catch {
                return nil
            }
            defer { turn.signal() }

            if !queue.isEmpty {
                guard let element = queue.dequeue() else {
                    preconditionFailure("a non-empty queue dequeues an element")
                }
                return element
            }

            while !upstreamDone {
                guard let element = await box.next() else {
                    // swift-linter:disable:next state split across await
                    // REASON: `turn` lets one call of `next()` run at a time, so no other call changes `upstreamDone` across the await.
                    upstreamDone = true

                    let finals = transducer.complete(&state)
                    if !finals.isEmpty {
                        for output in finals.dropFirst() { queue.enqueue(output) }
                        return finals.first
                    }
                    return nil
                }

                let outputs = transducer.step(element, &state)
                if !outputs.isEmpty {
                    for output in outputs.dropFirst() { queue.enqueue(output) }
                    return outputs.first
                }
            }

            return nil
        }
    }

    extension Async.Stream {

        public func transduce<Output: Sendable, State: Sendable>(
            with transducer: Transducer<Output, State>
        ) -> Async.Stream<Output> {
            Async.Stream<Output> { [self] in
                let run = Async.Stream<Element>.Transducer<Output, State>.Run(
                    upstream: self,
                    transducer: transducer
                )
                return Async.Stream<Output>.Iterator {
                    await run.next()
                }
            }
        }
    }
#endif
