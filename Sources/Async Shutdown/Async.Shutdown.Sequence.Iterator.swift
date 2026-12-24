#if !hasFeature(Embedded)
    internal import Async_Promise
    internal import Ownership

    extension Async.Shutdown.Sequence {

        public struct Iterator: AsyncIteratorProtocol {

            // SAFETY: next(isolation:) is mutating and starts one task that touches the base iterator; it returns after that task answered, or ends the sequence and never touches the base again.
            let base: Ownership.Mutable<Base.AsyncIterator>.Unchecked
            var isEnded = false

            init(_ base: Base.AsyncIterator) {
                self.base = Ownership.Mutable<Base.AsyncIterator>.Unchecked(base)
            }
        }
    }

    extension Async.Shutdown.Sequence.Iterator {

        public mutating func next() async throws(Base.Failure) -> Base.Element? {
            try await next(isolation: #isolation)
        }

        public mutating func next(
            isolation actor: isolated (any Actor)?
        ) async throws(Base.Failure) -> Base.Element? {
            guard !isEnded, !Async.Shutdown.isRequested else {
                isEnded = true
                return nil
            }
            let answer = Async.Promise<Result<Base.Element?, Base.Failure>>()
            let task = Task { [base] in
                do throws(Base.Failure) {
                    answer.fulfill(.success(try await base.mutable.value.next(isolation: nil)))
                } catch {
                    answer.fulfill(.failure(error))
                }
            }
            let result = await Async.Shutdown.handling {
                await withTaskCancellationHandler {
                    await answer.value()
                } onCancel: {
                    task.cancel()
                }
            } onRequest: {
                answer.fulfill(.success(nil))
                task.cancel()
            }
            do throws(Base.Failure) {
                let element = try result.get()
                isEnded = element == nil
                return element
            } catch {
                isEnded = true
                throw error
            }
        }
    }
#endif
