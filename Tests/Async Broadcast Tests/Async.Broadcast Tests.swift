#if Dictionary
    import Async_Broadcast

    #if canImport(Async_Broadcast)

        import Async
        import Async_Test_Support
        import Async_Channel
        import Async_Promise
        import Ownership
        import Testing

        enum `Async.Broadcast Tests` {}

        extension Async.Channel.Sender where Element: ~Copyable {

            fileprivate consuming func report(_ element: consuming sending Element) {
                if case .refused = offer(element) { Issue.record("the channel took no more") }
                finish()
            }
        }

        extension `Async.Broadcast Tests` {
            @Suite
            struct `Async broadcasts deliver values to their subscribers` {

                @Test(.timeLimit(.minutes(1)))
                func `Single subscriber receives all elements`() async throws {
                    let broadcast = Async.Broadcast<Int, Never>()
                    let subscription = broadcast.subscribe()

                    broadcast.send(1)
                    broadcast.send(2)
                    broadcast.send(3)
                    broadcast.finish()

                    var received: [Int] = []
                    for try await value in subscription {
                        received.append(value)
                    }

                    #expect(received == [1, 2, 3])
                }

                @Test(.timeLimit(.minutes(1)))
                func `Multiple subscribers each receive all elements`() async throws {
                    let broadcast = Async.Broadcast<Int, Never>()
                    let sub1 = broadcast.subscribe()
                    let sub2 = broadcast.subscribe()

                    broadcast.send(1)
                    broadcast.send(2)
                    broadcast.finish()

                    let task1 = Task {
                        var received: [Int] = []
                        for try await value in sub1 {
                            received.append(value)
                        }
                        return received
                    }

                    let task2 = Task {
                        var received: [Int] = []
                        for try await value in sub2 {
                            received.append(value)
                        }
                        return received
                    }

                    let result1 = try await task1.value
                    let result2 = try await task2.value

                    #expect(result1 == [1, 2])
                    #expect(result2 == [1, 2])
                }

                @Test(.timeLimit(.minutes(1)))
                func `Late subscriber only sees new elements`() async throws {
                    let broadcast = Async.Broadcast<Int, Never>()

                    broadcast.send(1)

                    let subscription = broadcast.subscribe()

                    broadcast.send(2)
                    broadcast.send(3)
                    broadcast.finish()

                    var received: [Int] = []
                    for try await value in subscription {
                        received.append(value)
                    }

                    #expect(received == [2, 3])
                }

                @Test
                func `The finished query reflects broadcast state`() {
                    let broadcast = Async.Broadcast<Int, Never>()
                    #expect(broadcast.isFinished == false)
                    broadcast.finish()
                    #expect(broadcast.isFinished == true)
                }

                @Test(.timeLimit(.minutes(1)))
                func `Subscriber suspends until element available`() async throws {
                    let broadcast = Async.Broadcast<Int, Never>()
                    let subscription = broadcast.subscribe()
                    let started = Async.Gate()

                    let receiveTask = Task { () -> Int? in
                        started.open()
                        var iterator = subscription.makeAsyncIterator()
                        return try await iterator.next()
                    }

                    await started.wait()

                    broadcast.send(42)

                    let result = try await receiveTask.value
                    #expect(result == 42)
                }

                @Test(.timeLimit(.minutes(1)))
                func `Subscriber resumes with nil on finish`() async throws {
                    let broadcast = Async.Broadcast<Int, Never>()
                    let subscription = broadcast.subscribe()
                    let started = Async.Gate()

                    let receiveTask = Task { () -> Int? in
                        started.open()
                        var iterator = subscription.makeAsyncIterator()
                        return try await iterator.next()
                    }

                    await started.wait()

                    broadcast.finish()

                    let result = try await receiveTask.value
                    #expect(result == nil)
                }

                @Test(.timeLimit(.minutes(1)))
                func `Cancel subscription stops iteration`() async throws {
                    let broadcast = Async.Broadcast<Int, Never>()
                    let subscription = broadcast.subscribe()
                    let started = Async.Gate()

                    let receiveTask = Task { () -> Int? in
                        started.open()
                        var iterator = subscription.makeAsyncIterator()
                        return try await iterator.next()
                    }

                    await started.wait()

                    subscription.cancel()

                    let result = try await receiveTask.value
                    #expect(result == nil)
                }

                @Test(.timeLimit(.minutes(1)))
                func `A next in a task that is cancelled already throws and leaves the subscription usable`() async throws {
                    let broadcast = Async.Broadcast<Int, Never>()
                    let subscription = broadcast.subscribe()

                    let task = Task {
                        while !Task.isCancelled { await Async.Test.interleave() }
                        var iterator = subscription.makeAsyncIterator()
                        return try await iterator.next()
                    }
                    task.cancel()
                    await #expect(throws: Async.Broadcast<Int, Never>.Interruption.cancelled) { try await task.value }

                    broadcast.send(1)
                    var iterator = subscription.makeAsyncIterator()
                    #expect(try await iterator.next() == 1)
                }

                @Test(.timeLimit(.minutes(1)))
                func `A subscription cancelled before it is read ends at once`() async throws {
                    let broadcast = Async.Broadcast<Int, Never>()
                    let subscription = broadcast.subscribe()
                    subscription.cancel()
                    broadcast.send(1)

                    var iterator = subscription.makeAsyncIterator()
                    #expect(try await iterator.next() == nil)
                }

                @Test(.timeLimit(.minutes(1)))
                func `Elements delivered in order`() async throws {

                    let broadcast = Async.Broadcast<Int, Never>(bound: .newest(100))
                    let subscription = broadcast.subscribe()

                    for i in (1...100) {
                        broadcast.send(i)
                    }
                    broadcast.finish()

                    var received: [Int] = []
                    for try await value in subscription {
                        received.append(value)
                    }

                    #expect(received == Array(1...100))
                }

                @Test(.timeLimit(.minutes(1)))
                func `Send after finish is ignored`() async throws {
                    let broadcast = Async.Broadcast<Int, Never>()
                    let subscription = broadcast.subscribe()

                    broadcast.send(1)
                    broadcast.finish()
                    broadcast.send(2)

                    var received: [Int] = []
                    for try await value in subscription {
                        received.append(value)
                    }

                    #expect(received == [1])
                }

                @Test(.timeLimit(.minutes(1)))
                func `Task cancellation throws cancelled error`() async {
                    let broadcast = Async.Broadcast<Int, Never>()
                    let subscription = broadcast.subscribe()
                    let started = Async.Gate()

                    let receiveTask = Task {
                        started.open()
                        var iterator = subscription.makeAsyncIterator()
                        return try await iterator.next()
                    }

                    await started.wait()

                    receiveTask.cancel()

                    do {
                        _ = try await receiveTask.value
                        Issue.record("Expected cancellation error")
                    } catch let error as Async.Broadcast<Int, Never>.Interruption {
                        #expect(error == .cancelled)
                    } catch {
                        Issue.record("Unexpected error type: \(error)")
                    }
                }
            }
        }

        extension `Async.Broadcast Tests` {
            @Suite
            struct `Async broadcasts preserve delivery under concurrent load` {

                private func yieldProgress(iterations: Int = 50) async {
                    await Async.Test.interleave(iterations)
                }

                @Test(.timeLimit(.minutes(1)))
                func `All subscribers receive all elements - no loss`() async throws {

                    for round in 0..<20 {
                        let elementCount = 50

                        let broadcast = Async.Broadcast<Int, Never>(bound: .newest(Cardinal(UInt(elementCount))))
                        let subscriberCount = 5

                        let subscriptions = (0..<subscriberCount).map { _ in
                            broadcast.subscribe()
                        }

                        let consumerTasks = subscriptions.map { subscription in
                            Task {
                                var received: [Int] = []
                                for try await value in subscription {
                                    received.append(value)
                                }
                                return received
                            }
                        }

                        await yieldProgress(iterations: 20)

                        for i in (0..<elementCount) {
                            broadcast.send(i)
                        }
                        broadcast.finish()

                        for (index, task) in consumerTasks.enumerated() {
                            let received = try await task.value

                            #expect(
                                received.count == elementCount,
                                "Round \(round), subscriber \(index): count \(received.count) != \(elementCount)"
                            )
                            #expect(
                                received == Array(0..<elementCount),
                                "Round \(round), subscriber \(index): elements mismatch"
                            )
                        }
                    }
                }

                @Test(.timeLimit(.minutes(1)))
                func `Cancellation racing with send - token matching correctness`() async throws {

                    for round in 0..<30 {
                        let elementCount = 20
                        let broadcast = Async.Broadcast<Int, Never>(bound: .newest(Cardinal(UInt(elementCount))))
                        let subscriberCount = 10

                        let subscriptions = (0..<subscriberCount).map { _ in
                            broadcast.subscribe()
                        }
                        let drained = (0..<subscriberCount).map { _ in Async.Gate() }

                        let consumerTasks = subscriptions.enumerated().map { index, subscription in
                            Task {
                                var received: [Int] = []
                                var iterator = subscription.makeAsyncIterator()
                                while true {
                                    do {
                                        guard let value = try await iterator.next() else {
                                            break
                                        }
                                        received.append(value)
                                        if value == 0 { drained[index].open() }
                                    } catch let error as Async.Broadcast<Int, Never>.Interruption {
                                        #expect(
                                            error == .cancelled,
                                            "Round \(round), subscriber \(index): Expected .cancelled, got \(error)"
                                        )
                                        return (index, received, true)
                                    } catch {
                                        #expect(
                                            Bool(false),
                                            "Round \(round), subscriber \(index): Unexpected error: \(error)"
                                        )
                                        break
                                    }
                                }
                                return (index, received, false)
                            }
                        }

                        broadcast.send(0)

                        for gate in drained {
                            await gate.wait()
                        }

                        let cancelled = Array(stride(from: 0, to: subscriberCount, by: 2))
                        for i in cancelled {
                            consumerTasks[i].cancel()
                        }

                        var cancelledCount = 0
                        for i in cancelled {
                            let (index, received, wasCancelled) = await consumerTasks[i].value
                            if wasCancelled { cancelledCount += 1 }
                            #expect(wasCancelled, "Round \(round), subscriber \(index): not cancelled")
                            #expect(
                                received == [0],
                                "Round \(round), cancelled subscriber \(index): received \(received)"
                            )
                        }

                        for i in 1..<elementCount {
                            broadcast.send(i)
                            await Async.Test.interleave()
                        }
                        broadcast.finish()

                        for i in stride(from: 1, to: subscriberCount, by: 2) {
                            let (index, received, wasCancelled) = await consumerTasks[i].value
                            #expect(!wasCancelled, "Round \(round), subscriber \(index): cancelled")
                            #expect(
                                received == Array(0..<elementCount),
                                "Round \(round), subscriber \(index): Expected all elements"
                            )
                        }

                        #expect(cancelledCount == cancelled.count, "Round \(round): \(cancelledCount) cancellations")
                    }
                }

                @Test(.timeLimit(.minutes(1)))
                func `Finish racing with pending subscribers - all resume with nil`() async throws {

                    for round in 0..<30 {
                        let broadcast = Async.Broadcast<Int, Never>()
                        let subscriberCount = 15
                        let preBufferedCount = 5

                        for i in (0..<preBufferedCount) {
                            broadcast.send(i)
                        }

                        let subscriptions = (0..<subscriberCount).map { _ in
                            broadcast.subscribe()
                        }

                        let consumerTasks = subscriptions.map { subscription in
                            Task { () -> [Int] in
                                var received: [Int] = []
                                for try await value in subscription {
                                    received.append(value)
                                }
                                return received
                            }
                        }

                        await yieldProgress()

                        broadcast.finish()

                        for (index, task) in consumerTasks.enumerated() {
                            let received = try await task.value

                            #expect(
                                received.isEmpty,
                                "Round \(round), subscriber \(index): Expected empty, got \(received.count) elements"
                            )
                        }
                    }
                }

                @Test(.timeLimit(.minutes(1)))
                func `Many subscribers with interleaved send and cancel`() async throws {

                    let subscriberCount = 20
                    let elementCount = 500
                    let broadcast = Async.Broadcast<Int, Never>(bound: .newest(Cardinal(UInt(elementCount))))

                    typealias Results = Async.Channel<(id: Int, elements: [Int], terminatedViaCancellation: Bool), Never>
                    let results = Results.ends(capacity: Cardinal(UInt(subscriberCount)))
                    var completed = results.receiver
                    let ready = Async.Channel<Int, Never>.ends(capacity: Cardinal(UInt(subscriberCount)))
                    var started = ready.receiver

                    var subscriberTasks: [(id: Int, task: Task<Void, Never>)] = []

                    for id in (0..<subscriberCount) {
                        let result = Ownership.Slot(results.sender.another())
                        let start = Ownership.Slot(ready.sender.another())
                        let task = Task {
                            let subscription = broadcast.subscribe()
                            var received: [Int] = []
                            var terminatedViaCancellation = false

                            var iterator = subscription.makeAsyncIterator()
                            start.take()?.report(id)

                            loop: while true {
                                do {
                                    guard let value = try await iterator.next() else {
                                        break loop
                                    }
                                    received.append(value)
                                    await Async.Test.interleave()
                                } catch let error as Async.Broadcast<Int, Never>.Interruption {

                                    #expect(
                                        error == .cancelled,
                                        "Subscriber \(id): Unexpected broadcast error: \(error)"
                                    )
                                    terminatedViaCancellation = true
                                    break loop
                                } catch {

                                    #expect(
                                        Bool(false),
                                        "Subscriber \(id): Unexpected error type: \(error)"
                                    )
                                    break loop
                                }
                            }

                            result.take()?.report((id: id, elements: received, terminatedViaCancellation: terminatedViaCancellation))
                        }
                        subscriberTasks.append((id: id, task: task))
                    }

                    let idsToCancel = Set(stride(from: 0, to: subscriberCount, by: 3))
                    let controlSubscriberID = 0

                    for _ in 0..<subscriberCount {
                        _ = try await started.next()
                    }
                    ready.sender.finish()

                    let controlTask = subscriberTasks[controlSubscriberID].task
                    controlTask.cancel()
                    await controlTask.value

                    await withTaskGroup(of: Void.self) { group in

                        group.addTask {
                            for i in 0..<elementCount {
                                broadcast.send(i)
                                if i % 20 == 0 { await Async.Test.interleave() }
                            }
                            broadcast.finish()
                        }

                        group.addTask { [subscriberTasks] in
                            await Async.Test.interleave(10)
                            for entry in subscriberTasks
                            where
                                idsToCancel.contains(entry.id) && entry.id != controlSubscriberID
                            {
                                entry.task.cancel()
                            }
                        }

                        group.addTask { [subscriberTasks] in
                            for entry in subscriberTasks {
                                await entry.task.value
                            }
                        }
                    }

                    results.sender.finish()

                    var completedSubscribers = 0
                    var cancelledSubscribers = 0

                    while let result = try await completed.next() {
                        completedSubscribers += 1

                        for (previous, next) in zip(result.elements, result.elements.dropFirst()) {
                            #expect(
                                next > previous,
                                "Subscriber \(result.id): Out of order: \(previous) -> \(next)"
                            )
                        }

                        #expect(
                            Set(result.elements).count == result.elements.count,
                            "Subscriber \(result.id): Duplicate elements detected"
                        )

                        for value in result.elements {
                            #expect(
                                (0..<elementCount).contains(value),
                                "Subscriber \(result.id): Value \(value) out of range [0, \(elementCount))"
                            )
                        }

                        if result.terminatedViaCancellation {
                            cancelledSubscribers += 1
                            #expect(
                                idsToCancel.contains(result.id),
                                "Subscriber \(result.id): Unexpected cancellation"
                            )
                        } else {
                            #expect(
                                result.elements == Array(0..<elementCount),
                                "Subscriber \(result.id): A non-cancelled subscriber must receive every element"
                            )
                        }

                        if result.id == controlSubscriberID {
                            #expect(result.terminatedViaCancellation)
                            #expect(result.elements.isEmpty)
                        }
                    }

                    #expect(
                        completedSubscribers == subscriberCount,
                        "Expected \(subscriberCount) subscribers to terminate, got \(completedSubscribers)"
                    )
                    #expect(cancelledSubscribers > 0, "Expected at least one subscriber cancellation")
                }

                @Test(.timeLimit(.minutes(1)))
                func `Buffer trimming with slow subscriber`() async throws {

                    let bufferCapacity: Cardinal = 20
                    let broadcast = Async.Broadcast<Int, Never>(bound: .newest(bufferCapacity))
                    let elementCount = 100

                    let fastSub = broadcast.subscribe()
                    let slowSub = broadcast.subscribe()

                    let taken = Taken()
                    let fastTask = Task {
                        var received: [Int] = []
                        for try await value in fastSub {
                            received.append(value)
                            taken.count.store(received.count, ordering: .releasing)
                        }
                        return received
                    }

                    let slowTask = Task {
                        var received: [Int] = []
                        var iterator = slowSub.makeAsyncIterator()
                        while let value = try await iterator.next() {
                            received.append(value)

                            await Async.Test.interleave(10)
                        }
                        return received
                    }

                    Task {
                        for i in 0..<elementCount {
                            broadcast.send(i)
                            while taken.count.load(ordering: .acquiring) <= i { await Async.Test.interleave() }
                        }
                        broadcast.finish()
                    }

                    let fastReceived = try await fastTask.value
                    let slowReceived = try await slowTask.value

                    #expect(
                        fastReceived == Array(0..<elementCount),
                        "Fast subscriber should receive all elements in order"
                    )

                    for i in (1..<slowReceived.count) {
                        #expect(
                            slowReceived[i] > slowReceived[i - 1],
                            "Slow subscriber elements out of order at index \(i)"
                        )
                    }

                    #expect(
                        Set(slowReceived).count == slowReceived.count,
                        "Slow subscriber has duplicates"
                    )

                    for value in slowReceived {
                        #expect(
                            (0..<elementCount).contains(value),
                            "Slow subscriber received out-of-range value: \(value)"
                        )
                    }
                }

                @Test(.timeLimit(.minutes(1)))
                func `Sequential next usage is correct`() async throws {

                    let broadcast = Async.Broadcast<Int, Never>()
                    let subscription = broadcast.subscribe()

                    for i in (0..<10) {
                        broadcast.send(i)
                    }
                    broadcast.finish()

                    var received: [Int] = []
                    for try await value in subscription {
                        received.append(value)
                    }

                    #expect(received == Array(0..<10))
                }
            }
        }

        extension `Async.Broadcast Tests` {
            @Suite
            struct `Async broadcasts preserve subscription behavior` {
                @Test(.timeLimit(.minutes(1)))
                func `Send trims the replay buffer to bufferLimit behind a stalled subscriber, which observes loss`()
                    async throws
                {

                    let bufferLimit = 4
                    let broadcast = Async.Broadcast<Int, Never>(bound: .newest(Cardinal(UInt(bufferLimit))))

                    let stalled = broadcast.subscribe()

                    let elementCount = 50
                    for i in (0..<elementCount) {
                        broadcast.send(i)
                    }
                    broadcast.finish()

                    var received: [Int] = []
                    for try await value in stalled {
                        received.append(value)
                    }

                    #expect(received == Array((elementCount - bufferLimit)..<elementCount))
                }

                @Test(.timeLimit(.minutes(1)))
                func `Loss fires with a positive dropped count when a lagging subscriber's cursor is advanced past drops`()
                    async throws
                {
                    let bufferLimit = 4
                    let recorder = LossRecorder()
                    let broadcast = Async.Broadcast<Int, Never>(bound: .newest(Cardinal(UInt(bufferLimit)))) { loss in
                        recorder.record(loss)
                    }

                    let stalled = broadcast.subscribe()

                    let elementCount = 50
                    for i in (0..<elementCount) {
                        broadcast.send(i)
                    }
                    broadcast.finish()

                    var received: [Int] = []
                    for try await value in stalled {
                        received.append(value)
                    }

                    #expect(received == Array((elementCount - bufferLimit)..<elementCount))

                    let losses = recorder.events

                    #expect(!losses.isEmpty, "Expected at least one Loss signal for the stalled subscriber")
                    for loss in losses {
                        #expect(
                            loss.droppedCount > 0,
                            "droppedCount must be positive — this signal only fires on genuine lag"
                        )
                        #expect(loss.reason == .capacityLimit)
                    }

                    #expect(losses.last?.resumingAtIndex == UInt64(elementCount - bufferLimit))

                    #expect(Set(losses.map(\.subscriberID)).count == 1)

                    #expect(losses.reduce(0) { $0 + Int(clamping: $1.droppedCount) } >= elementCount - bufferLimit)
                }

                @Test(.timeLimit(.minutes(1)))
                func `Loss does not fire when no subscriber lags`() async throws {
                    let recorder = LossRecorder()

                    let broadcast = Async.Broadcast<Int, Never>(bound: .newest(100)) { loss in
                        recorder.record(loss)
                    }
                    let subscription = broadcast.subscribe()

                    for i in (0..<10) {
                        broadcast.send(i)
                    }
                    broadcast.finish()

                    var received: [Int] = []
                    for try await value in subscription {
                        received.append(value)
                    }

                    #expect(received == Array(0..<10))
                    #expect(
                        recorder.events.isEmpty,
                        "No subscriber lagged behind the (never-trimmed) buffer; Loss must not fire"
                    )
                }

                @Test(.timeLimit(.minutes(1)))
                func `Loss does not fire for a subscriber that joins late, since replay from the current window is not loss`()
                    async throws
                {
                    let bufferLimit = 4
                    let recorder = LossRecorder()
                    let broadcast = Async.Broadcast<Int, Never>(bound: .newest(Cardinal(UInt(bufferLimit)))) { loss in
                        recorder.record(loss)
                    }

                    for i in (0..<20) {
                        broadcast.send(i)
                    }

                    #expect(recorder.events.isEmpty)

                    let lateSubscriber = broadcast.subscribe()

                    for i in (20..<24) {
                        broadcast.send(i)
                    }
                    broadcast.finish()

                    var received: [Int] = []
                    for try await value in lateSubscriber {
                        received.append(value)
                    }

                    #expect(received == Array(20..<24))
                    #expect(
                        recorder.events.isEmpty,
                        "A subscriber that joins after a drop must never be reported as lagging — its cursor starts at the current window"
                    )
                }

                @Test(.timeLimit(.minutes(1)))
                func `Loss accounts for multiple lagging subscribers individually`() async throws {
                    let bufferLimit = 4
                    let recorder = LossRecorder()
                    let broadcast = Async.Broadcast<Int, Never>(bound: .newest(Cardinal(UInt(bufferLimit)))) { loss in
                        recorder.record(loss)
                    }

                    let stalledA = broadcast.subscribe()
                    let stalledB = broadcast.subscribe()

                    let elementCount = 30
                    for i in (0..<elementCount) {
                        broadcast.send(i)
                    }
                    broadcast.finish()

                    var receivedA: [Int] = []
                    for try await value in stalledA { receivedA.append(value) }
                    var receivedB: [Int] = []
                    for try await value in stalledB { receivedB.append(value) }

                    #expect(receivedA == Array((elementCount - bufferLimit)..<elementCount))
                    #expect(receivedB == Array((elementCount - bufferLimit)..<elementCount))

                    let losses = recorder.events
                    let subscriberIDs = Set(losses.map(\.subscriberID))

                    #expect(
                        subscriberIDs.count == 2,
                        "Expected loss events for exactly 2 distinct lagging subscribers, got \(subscriberIDs)"
                    )
                    for id in subscriberIDs {
                        let idLosses = losses.filter { $0.subscriberID == id }
                        #expect(!idLosses.isEmpty)
                        for loss in idLosses {
                            #expect(loss.droppedCount > 0)
                            #expect(loss.reason == .capacityLimit)
                        }
                    }
                }

                @Test(.timeLimit(.minutes(1)))
                func
                    `Async broadcasts deliver repeated buffered values without an onLoss handler and Loss.Reason equality holds`()
                    async throws
                {

                    let bufferLimit = 4
                    let broadcast = Async.Broadcast<Int, Never>(bound: .newest(Cardinal(UInt(bufferLimit))))
                    let stalled = broadcast.subscribe()

                    let elementCount = 20
                    for i in (0..<elementCount) {
                        broadcast.send(i)
                    }
                    broadcast.finish()

                    var received: [Int] = []
                    for try await value in stalled { received.append(value) }

                    #expect(received == Array((elementCount - bufferLimit)..<elementCount))

                    #expect(Async.Broadcast<Int, Never>.Loss.Reason.capacityLimit == .capacityLimit)
                }
            }
        }

        extension `Async.Broadcast Tests` {
            @Suite
            struct `A broadcast replays its newest elements to a late subscriber` {
                @Test(.timeLimit(.minutes(1)), arguments: [0, 1, 3, 10] as [Cardinal])
                func `A late subscriber starts with the newest elements and goes on`(_ replay: Cardinal) async throws {
                    let broadcast = Async.Broadcast<Int, Never>(replay: replay)
                    for element in 0..<5 { broadcast.send(element) }
                    let between = broadcast.subscribe()
                    broadcast.send(5)
                    broadcast.finish()
                    let after = broadcast.subscribe()

                    let count = Int(clamping: replay)
                    #expect(try await between.reduce(into: []) { $0.append($1) } == Array(max(0, 5 - count)..<6))
                    #expect(try await after.reduce(into: []) { $0.append($1) } == Array(max(0, 6 - count)..<6))
                }

                @Test(.timeLimit(.minutes(1)))
                func `A subscriber after a failure gets the replay and then the failure`() async throws {
                    let broadcast = Async.Broadcast<Int, Refusal>(replay: 2)
                    for element in 0..<5 { broadcast.send(element) }
                    broadcast.fail(Refusal(code: 1))
                    let subscription = broadcast.subscribe()
                    var iterator = subscription.makeAsyncIterator()
                    #expect(try await iterator.next() == 3)
                    #expect(try await iterator.next() == 4)
                    await #expect(throws: Async.Broadcast<Int, Refusal>.Interruption.failed(Refusal(code: 1))) { try await subscription.first { _ in true } }
                }

                @Test(.timeLimit(.minutes(1)))
                func `A bound smaller than the replay is the most a late subscriber starts with, and is no loss`() async throws {
                    // SAFETY: a deinit or a loss is told synchronously from any thread, so an actor cannot hold it.
                    let losses = Lock(0)
                    let broadcast = Async.Broadcast<Int, Never>(replay: 10) { _ in losses.withLock { $0 += 1 } }
                    for element in 0..<10 { broadcast.send(element) }
                    let small = broadcast.subscribe(bound: .newest(2))
                    broadcast.finish()
                    #expect(try await small.reduce(into: []) { $0.append($1) } == [8, 9])
                    #expect(losses.withLock { $0 } == 0)
                }

                @Test(.timeLimit(.minutes(1)))
                func `A current value is read at once and comes first to every subscriber`() async throws {
                    let broadcast = Async.Broadcast<Int, Never>(current: 1)
                    #expect(broadcast.current == 1)
                    let first = broadcast.subscribe()
                    broadcast.send(2)
                    #expect(broadcast.current == 2)
                    let second = broadcast.subscribe()
                    broadcast.finish()
                    #expect(broadcast.current == 2)

                    #expect(try await first.reduce(into: []) { $0.append($1) } == [1, 2])
                    #expect(try await second.reduce(into: []) { $0.append($1) } == [2])
                }

                @Test
                func `There is no current value before the first element or without replay`() {
                    let empty = Async.Broadcast<Int, Never>(replay: 1)
                    #expect(empty.current == nil)

                    let without = Async.Broadcast<Int, Never>()
                    let subscription = without.subscribe()
                    without.send(1)
                    #expect(without.current == nil)
                    subscription.cancel()
                }
            }
        }

        private final class Taken: Sendable { let count = Atomic(0) }

        private final class LossRecorder: Sendable {
            // SAFETY: a deinit or a loss is told synchronously from any thread, so an actor cannot hold it.
            private let kept = Lock<[Async.Broadcast<Int, Never>.Loss]>([])

            var events: [Async.Broadcast<Int, Never>.Loss] { kept.withLock { $0 } }

            func record(_ event: Async.Broadcast<Int, Never>.Loss) {
                kept.withLock { $0.append(event) }
            }
        }

    #endif
#endif
