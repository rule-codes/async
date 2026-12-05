#if Semaphore
    extension Async.Semaphore {

        public struct Metrics: Sendable, Equatable {

            public var acquisitions: UInt64

            public var releases: UInt64

            public var timeouts: UInt64

            public var cancellations: UInt64

            public var peak: Int

            public var outstanding: Int

            public var waiters: Int

            @usableFromInline
            init() {
                self.acquisitions = 0
                self.releases = 0
                self.timeouts = 0
                self.cancellations = 0
                self.peak = 0
                self.outstanding = 0
                self.waiters = 0
            }
        }
    }

    extension Async.Semaphore.Metrics {
        @available(*, deprecated, renamed: "peak")
        public var peakOutstanding: Int {
            get { peak }
            set { peak = newValue }
        }

        @available(*, deprecated, renamed: "outstanding")
        public var currentOutstanding: Int {
            get { outstanding }
            set { outstanding = newValue }
        }

        @available(*, deprecated, renamed: "waiters")
        public var currentWaiters: Int {
            get { waiters }
            set { waiters = newValue }
        }
    }
#endif
