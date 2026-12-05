#if Deque
    import Async
    import Async_Channel
    import Tagged
    import Testing

    enum `Async.Channel Benchmark Tests` {}

    extension `Async.Channel Benchmark Tests` {
        @Suite(.serialized)
        struct `Async channel benchmarks preserve delivery under repeated execution` {
            static let iterations = 1_000
        }
    }
#endif
