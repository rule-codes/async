# async

Use this package when you are building a concurrency type yourself and need one of its small parts: a lock (Async.Mutex<Value>), a one-shot value that many waiters await (Async.Promise<Value>, Async.Gate), a cancellation source with handlers (Async.Cancellation.Source), a single-slot hand-off (Async.Publication<Value>), a backpressure...

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/async", branch: "main")`
- `.product(name: "Async Callback", package: "async")`
- `.product(name: "Async Continuation", package: "async")`
- `.product(name: "Async Lifecycle", package: "async")`
- `.product(name: "Async Precedence", package: "async")`
- `.product(name: "Async Promise", package: "async")`
- `.product(name: "Async Publication", package: "async")`
- `.product(name: "Async", package: "async")`
- `.product(name: "Async Waiter", package: "async")`
- `.product(name: "Async Semaphore", package: "async")`
- `.product(name: "Async Channel", package: "async")`
- `.product(name: "Async Broadcast", package: "async")`
- `.product(name: "Async Stream", package: "async")`
- `.product(name: "Async Fanout", package: "async")`
- `.product(name: "Async Backlog", package: "async")`
- `.product(name: "Async Shutdown", package: "async")`

## Products

- `Async Callback` (library)
- `Async Continuation` (library)
- `Async Lifecycle` (library)
- `Async Precedence` (library)
- `Async Promise` (library)
- `Async Publication` (library)
- `Async` (library)
- `Async Waiter` (library)
- `Async Semaphore` (library)
- `Async Channel` (library)
- `Async Broadcast` (library)
- `Async Stream` (library)
- `Async Fanout` (library)
- `Async Backlog` (library)
- `Async Shutdown` (library)

## Traits

- `Clock`
- `Dictionary`
- `Deque`
- `Waiter`
- `Semaphore`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Async

- `Async` (enum)

### Async_Broadcast

- `Async.Broadcast` (class)
- `Async.Broadcast.Bound` (enum)
- `Async.Broadcast.Interruption` (enum)
- `Async.Broadcast.Loss` (struct)
- `Async.Broadcast.Loss.Reason` (enum)
- `Async.Broadcast.Next` (enum)
- `Async.Broadcast.Subscription` (struct)
- `Async.Broadcast.Subscription.Iterator` (struct)

### Async_Callback

- `Async.Callback` (struct)

### Async_Channel

- `Async.Channel` (enum)
- `Async.Channel.Ends` (struct)
- `Async.Channel.Interruption` (enum)
- `Async.Channel.Receiver` (struct)
- `Async.Channel.Refusal` (enum)
- `Async.Channel.Sender` (struct)
- `Async.Channel.Sent` (enum)

### Async_Continuation

- `Async.Continuation` (struct)
- `Async.Continuation.Unsafe` (struct)

### Async_Fanout

- `Async.Fanout` (struct)

### Async_Lifecycle

- `Async.Lifecycle` (enum)
- `Async.Lifecycle.Error` (enum)
- `Async.Lifecycle.State` (enum)
- `Async.Lifecycle.State.Shutdown` (struct)

### Async_Precedence

- `Async.Precedence` (enum)
- `Async.Precedence.Condition` (struct)

### Async_Promise

- `Async.Gate` (typealias)
- `Async.Promise` (class)

### Async_Publication

- `Async.Publication` (class)

### Async_Semaphore

- `Async.Semaphore` (class)
- `Async.Semaphore.Error` (typealias)
- `Async.Semaphore.Metrics` (struct)

### Async_Shutdown

- `Async.Shutdown` (class)
- `Async.Shutdown.Sequence` (struct)
- `Async.Shutdown.Sequence.Iterator` (struct)

### Async_Stream

- `Async.Stream` (struct)
- `Async.Stream.AsyncIterator` (typealias)
- `Async.Stream.Buffer` (struct)
- `Async.Stream.Buffer.Count` (enum)
- `Async.Stream.Buffer.Time` (enum)
- `Async.Stream.Buffer.Window` (enum)
- `Async.Stream.Combine` (struct)
- `Async.Stream.Concat` (struct)
- `Async.Stream.Connectable` (struct)
- `Async.Stream.Debounce` (enum)
- `Async.Stream.Distinct` (struct)
- `Async.Stream.Drop` (struct)
- `Async.Stream.Interval` (enum)
- `Async.Stream.Iterator` (struct)
- `Async.Stream.Iterator.Box` (typealias)
- `Async.Stream.Last` (enum)
- `Async.Stream.Latest` (struct)
- `Async.Stream.Map` (struct)
- `Async.Stream.Map.Flat` (struct)
- `Async.Stream.Map.Flat.Latest` (enum)
- `Async.Stream.Merge` (struct)
- `Async.Stream.Prefix` (struct)
- `Async.Stream.Repeat` (enum)
- `Async.Stream.Repeat.Interval` (enum)
- `Async.Stream.Replay` (enum)
- `Async.Stream.Sample` (struct)
- `Async.Stream.Scan` (enum)
- `Async.Stream.Share` (enum)
- `Async.Stream.Throttle` (enum)
- `Async.Stream.Timer` (enum)
- `Async.Stream.Timer.Value` (enum)
- `Async.Stream.Transducer` (struct)
- `Async.Stream.Unfold` (enum)
- `Async.Stream.Zip` (struct)

### Async_Waiter

- `Async.Waiter` (enum)
- `Async.Waiter.Entry` (struct)
- `Async.Waiter.Flag` (class)
- `Async.Waiter.Flag.Reason` (enum)
- `Async.Waiter.Queue` (enum)
- `Async.Waiter.Queue.Bounded` (typealias)
- `Async.Waiter.Queue.Drain` (typealias)
- `Async.Waiter.Queue.Flagged` (struct)
- `Async.Waiter.Queue.Flagged.Split` (struct)
- `Async.Waiter.Queue.Metadata` (typealias)
- `Async.Waiter.Queue.Unbounded` (typealias)
- `Async.Waiter.Resumption` (struct)
