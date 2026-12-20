#if Clock
    public import Async
    internal import Async_Semaphore
    internal import Buffer
    import Buffer_Linear
    internal import Buffer_Ring
    internal import Memory
    internal import Ownership
    import Buffer_Sharing
    internal import Storage
    import Store

    extension Async.Stream.Transducer {

        @usableFromInline
        final class Run: Sendable {
            @usableFromInline
            let transducer: Async.Stream<Element>.Transducer<Output, State>

            let progress: Async.Semaphore.Exclusive<Progress>

            package init(
                upstream: Async.Stream<Element>,
                transducer: Async.Stream<Element>.Transducer<Output, State>
            ) {
                self.transducer = transducer
                self.progress = .init(
                    Progress(box: .init(upstream.makeAsyncIterator()), state: transducer.initial())
                )
            }
        }
    }

    extension Async.Stream.Transducer.Run {
        @usableFromInline
        package func next() async -> Output? {
            do throws(Async.Semaphore.Error) {
                return try await progress.access { progress in
                    if let element = progress.queue.dequeue() {
                        return element
                    }
                    while !progress.upstreamDone {
                        guard let element = await progress.box.next() else {
                            progress.upstreamDone = true
                            let finals = transducer.complete(&progress.state)
                            for output in finals.dropFirst() { progress.queue.enqueue(output) }
                            return finals.first
                        }
                        let outputs = transducer.step(element, &progress.state)
                        if let first = outputs.first {
                            for output in outputs.dropFirst() { progress.queue.enqueue(output) }
                            return first
                        }
                    }
                    return nil
                }
            } catch {
                return nil
            }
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
