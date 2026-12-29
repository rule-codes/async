# async

Use this package when you are building a concurrency type yourself and need one of its small parts: a lock (Async.Mutex<Value>), a one-shot value that many waiters await (Async.Promise<Value>, Async.Gate), a cancellation source with handlers (Async.Cancellation.Source), a single-slot hand-off (Async.Publication<Value>), a backpressure...

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/async", branch: "main")`
- `.product(name: "Async Callback", package: "async")`
- `.product(name: "Async Continuation", package: "async")`
- `.product(name: "Async Lifecycle", package: "async")`
- `.product(name: "Async Precedence", package: "async")`
- `.product(name: "Async Promise", package: "async")`
- `.product(name: "Async Publication", package: "async")`
- `.product(name: "Async", package: "async")`
- `.product(name: "Async Waiter", package: "async")`, which needs `traits: ["Waiter"]` on the `.package` line
- `.product(name: "Async Semaphore", package: "async")`, which needs `traits: ["Semaphore"]` on the `.package` line
- `.product(name: "Async Channel", package: "async")`
- `.product(name: "Async Broadcast", package: "async")`
- `.product(name: "Async Fanout", package: "async")`
- `.product(name: "Async Backlog", package: "async")`
- `.product(name: "Async Order", package: "async")`
- `.product(name: "Async Shutdown", package: "async")`

SwiftPM knows a package by the last part of its address, so an app that takes this package, directly or through another, and also wants duemunk/async must take duemunk/async as a copy or fork under another name and give its `Async` module an alias with `moduleAliases`.

Module `Async` here has the same name as the one of vapor/core; to use both, write:

`.product(name: "Async", package: "core", moduleAliases: ["Async": "VaporAsync"])`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Storage` here has the same name as the one of supabase/supabase-swift; to use both, write:

`.product(name: "Storage", package: "supabase-swift", moduleAliases: ["Storage": "SupabaseStorage"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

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
- `Async Fanout` (library)
- `Async Backlog` (library)
- `Async Order` (library)
- `Async Shutdown` (library)

## Traits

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
- `Async.Bell` (class)
- `Async.Single` (class)

### Async_Backlog

- `Async.Backlog` (class)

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
- `Async.Channel.Marks` (struct)
- `Async.Channel.Pushed` (enum)
- `Async.Channel.Receiver` (struct)
- `Async.Channel.Receiver.Held` (struct)
- `Async.Channel.Receiver.Shared` (class)
- `Async.Channel.Refusal` (enum)
- `Async.Channel.Room` (enum)
- `Async.Channel.Sender` (struct)
- `Async.Channel.Sent` (enum)
- `Async.Channel.Watch` (class)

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

### Async_Order

- `Async.Order` (class)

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

### Async_Waiter

- `Async.Waiter` (enum)
- `Async.Waiter.Entry` (struct)
- `Async.Waiter.Flag` (class)
- `Async.Waiter.Flag.Reason` (enum)
- `Async.Waiter.Queue` (enum)
- `Async.Waiter.Queue.Drain` (typealias)
- `Async.Waiter.Queue.Flagged` (struct)
- `Async.Waiter.Queue.Flagged.Split` (struct)
- `Async.Waiter.Queue.Metadata` (typealias)
- `Async.Waiter.Queue.Unbounded` (typealias)
- `Async.Waiter.Resumption` (struct)
