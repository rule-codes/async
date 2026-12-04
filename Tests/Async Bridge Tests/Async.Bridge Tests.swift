#if Bridge
    import Async
    import Async_Test_Support
    import Async_Bridge
    import Testing

    enum `Async.Bridge Tests` {}

    extension `Async.Bridge Tests` {
        @Suite
        struct `Async bridges deliver values and preserve cancellation behavior` {

            @Test
            func `Next() does not observe Task cancellation`() async {

                let bridge = Async.Bridge<Int>()

                let task = Task { await bridge.next() }

                await Async.Test.interleave()

                task.cancel()

                await Async.Test.interleave()

                bridge.push(42)

                let result = await task.value
                #expect(result == 42, "cancelled consumer still receives the pushed element")
                #expect(task.isCancelled, "task should still report itself as cancelled")
            }

            @Test
            func `Next() returns nil after finish on cancelled task`() async {

                let bridge = Async.Bridge<Int>()

                let task = Task { await bridge.next() }

                await Async.Test.interleave()
                task.cancel()
                await Async.Test.interleave()

                bridge.finish()

                let result = await task.value
                #expect(result == nil, "cancelled consumer resumes with nil after finish()")
            }
        }
    }
#endif
