import Async_Lifecycle
import Async_Precedence
import Async_Publication
import Async_Test_Support
import Testing

@testable import Async_Promise

enum Core {
    enum Test {
        @Suite struct `Lifecycle transitions follow the shutdown order` {}
        @Suite struct `Precedence resolves competing completion outcomes` {}
        @Suite struct `Promises retain the first fulfilled value` {}
    }
}

extension Core.Test.`Lifecycle transitions follow the shutdown order` {
    @Test
    func `Open state has correct queries`() {
        var state: Async.Lifecycle.State = .open
        #expect(state.isOpen)
        let isActive = state.shutdown.isActive
        let isComplete = state.shutdown.isComplete
        #expect(!isActive)
        #expect(!isComplete)
    }

    @Test
    func `Closing state has correct queries`() {
        var state: Async.Lifecycle.State = .closing
        #expect(!state.isOpen)
        let isActive = state.shutdown.isActive
        let isComplete = state.shutdown.isComplete
        #expect(isActive)
        #expect(!isComplete)
    }

    @Test
    func `Closed state has correct queries`() {
        var state: Async.Lifecycle.State = .closed
        #expect(!state.isOpen)
        let isActive = state.shutdown.isActive
        let isComplete = state.shutdown.isComplete
        #expect(isActive)
        #expect(isComplete)
    }

    @Test
    func `Shutdown begin transitions open to closing`() {
        var state: Async.Lifecycle.State = .open
        let result = state.shutdown.begin()
        #expect(result)
        #expect(state == .closing)
    }

    @Test
    func `Shutdown begin is idempotent on closing`() {
        var state: Async.Lifecycle.State = .closing
        let result = state.shutdown.begin()
        #expect(!result)
        #expect(state == .closing)
    }

    @Test
    func `Each way a wait ends has its own word`() {
        #expect(Async.Lifecycle.Error.shutdown.description == "shutdown")
        #expect(Async.Lifecycle.Error.cancelled.description == "cancelled")
        #expect(Async.Lifecycle.Error.timeout.description == "timeout")
    }

    @Test(.timeLimit(.minutes(1)))
    func `A read of a promise that is about to wait looks again at its value`() async {
        let promise = Async.Promise<Int>()
        promise.fulfill(7)
        #expect(await promise.suspended() == 7)
    }

    @Test
    func `Shutdown begin is idempotent on closed`() {
        var state: Async.Lifecycle.State = .closed
        let result = state.shutdown.begin()
        #expect(!result)
        #expect(state == .closed)
    }

    @Test
    func `Shutdown complete transitions closing to closed`() {
        var state: Async.Lifecycle.State = .closing
        let result = state.shutdown.complete()
        #expect(result)
        #expect(state == .closed)
    }

    @Test
    func `Shutdown complete is idempotent on open`() {
        var state: Async.Lifecycle.State = .open
        let result = state.shutdown.complete()
        #expect(!result)
        #expect(state == .open)
    }

    @Test
    func `Shutdown complete is idempotent on closed`() {
        var state: Async.Lifecycle.State = .closed
        let result = state.shutdown.complete()
        #expect(!result)
        #expect(state == .closed)
    }

    @Test
    func `Full lifecycle open to closing to closed`() {
        var state: Async.Lifecycle.State = .open
        #expect(state.isOpen)

        let didBegin = state.shutdown.begin()
        #expect(didBegin)
        #expect(state == .closing)
        let isActive = state.shutdown.isActive
        let isComplete = state.shutdown.isComplete
        #expect(isActive)
        #expect(!isComplete)

        let didComplete = state.shutdown.complete()
        #expect(didComplete)
        #expect(state == .closed)
        let finalComplete = state.shutdown.isComplete
        #expect(finalComplete)
    }

    @Test
    func `Cannot skip closing state`() {
        var state: Async.Lifecycle.State = .open

        let result = state.shutdown.complete()
        #expect(!result)
        #expect(state == .open)
    }
}

extension Core.Test.`Precedence resolves competing completion outcomes` {
    @Test
    func `Shutdown takes precedence over every other outcome`() {
        let result = Async.Precedence.resolve(
            [.shutDown, .cancelled, .timedOut],
            success: "success",
            onShutdown: "shutdown",
            onCancelled: "cancelled",
            onTimeout: "timeout"
        )
        #expect(result == "shutdown")
    }

    @Test
    func `Cancelled dominates timeout and success`() {
        let result = Async.Precedence.resolve(
            [.cancelled, .timedOut],
            success: "success",
            onShutdown: "shutdown",
            onCancelled: "cancelled",
            onTimeout: "timeout"
        )
        #expect(result == "cancelled")
    }

    @Test
    func `Timeout takes precedence over success`() {
        let result = Async.Precedence.resolve(
            [.timedOut],
            success: "success",
            onShutdown: "shutdown",
            onCancelled: "cancelled",
            onTimeout: "timeout"
        )
        #expect(result == "timeout")
    }

    @Test
    func `Success when nothing is set`() {
        let result = Async.Precedence.resolve(
            [],
            success: "success",
            onShutdown: "shutdown",
            onCancelled: "cancelled",
            onTimeout: "timeout"
        )
        #expect(result == "success")
    }

    @Test
    func `Autoclosure lazily evaluates success outcome`() {
        var evaluated = false
        let result = Async.Precedence.resolve(
            [.shutDown],
            success: {
                evaluated = true
                return "success"
            }(),
            onShutdown: "shutdown",
            onCancelled: "cancelled",
            onTimeout: "timeout"
        )
        #expect(result == "shutdown")
        #expect(!evaluated)
    }
}

extension Core.Test.`Promises retain the first fulfilled value` {
    @Test
    func `Init creates unfulfilled promise`() {
        let promise = Async.Promise<Int>()
        #expect(!promise.isFulfilled)
        #expect(promise.fulfilled == nil)
    }

    @Test(.timeLimit(.minutes(1)))
    func `Value() does not observe Task cancellation`() async {

        let promise = Async.Promise<Int>()

        let task = Task { await promise.value() }

        do {
            try await Task.sleep(for: .milliseconds(20))
        } catch {}

        task.cancel()

        do {
            try await Task.sleep(for: .milliseconds(20))
        } catch {}

        #expect(promise.fulfill(42))

        let result = await task.value
        #expect(result == 42, "cancelled awaiter still receives the fulfilled value")
        #expect(task.isCancelled, "task should still report itself as cancelled")
    }

    @Test
    func `Fulfill sets value and returns true`() {
        let promise = Async.Promise<Int>()
        let result = promise.fulfill(42)
        #expect(result)
        #expect(promise.isFulfilled)
        #expect(promise.fulfilled == 42)
    }

    @Test
    func `Double fulfill returns false`() {
        let promise = Async.Promise<Int>()
        #expect(promise.fulfill(1))
        #expect(!promise.fulfill(2))

        #expect(promise.fulfilled == 1)
    }

    @Test(.timeLimit(.minutes(1)))
    func `Wait callback invoked immediately when fulfilled`() {
        let promise = Async.Promise<Int>()
        promise.fulfill(42)

        let publication = Async.Publication<Int>()
        promise.wait { value in
            publication.publish(value)
        }
        #expect(publication.take() == 42)
    }

    @Test(.timeLimit(.minutes(1)))
    func `Wait callback deferred until fulfill`() {
        let promise = Async.Promise<Int>()

        let publication = Async.Publication<Int>()
        promise.wait { value in
            publication.publish(value)
        }

        #expect(publication.take() == nil)

        promise.fulfill(99)
        #expect(publication.take() == 99)
    }

    @Test(.timeLimit(.minutes(1)))
    func `Multiple waiters all receive value`() {
        let promise = Async.Promise<Int>()

        let pub1 = Async.Publication<Int>()
        let pub2 = Async.Publication<Int>()
        let pub3 = Async.Publication<Int>()

        promise.wait { pub1.publish($0) }
        promise.wait { pub2.publish($0) }
        promise.wait { pub3.publish($0) }

        promise.fulfill(7)

        #expect(pub1.take() == 7)
        #expect(pub2.take() == 7)
        #expect(pub3.take() == 7)
    }

    @Test(.timeLimit(.minutes(1)))
    func `Gate open and wait`() {
        let gate = Async.Gate()
        #expect(!gate.isOpen)

        let publication = Async.Publication<Bool>()
        gate.wait {
            publication.publish(true)
        }
        #expect(publication.take() == nil)

        #expect(gate.open())
        #expect(gate.isOpen)
        #expect(publication.take() == true)
    }

    @Test
    func `Gate double open returns false`() {
        let gate = Async.Gate()
        #expect(gate.open())
        #expect(!gate.open())
    }

    #if !hasFeature(Embedded)
        @Test(.timeLimit(.minutes(1)))
        func `Async value returns fulfilled value`() async {
            let promise = Async.Promise<Int>()
            promise.fulfill(42)
            let value = await promise.value()
            #expect(value == 42)
        }

        @Test(.timeLimit(.minutes(1)))
        func `Async gate wait returns after open`() async {
            let gate = Async.Gate()
            gate.open()
            await gate.wait()

        }
    #endif
}
