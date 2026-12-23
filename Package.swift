// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "async",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Async Callback", targets: ["Async Callback"]),
        .library(name: "Async Continuation", targets: ["Async Continuation"]),
        .library(name: "Async Lifecycle", targets: ["Async Lifecycle"]),
        .library(name: "Async Precedence", targets: ["Async Precedence"]),
        .library(name: "Async Promise", targets: ["Async Promise"]),
        .library(name: "Async Publication", targets: ["Async Publication"]),
        .library(name: "Async", targets: ["Async"]),
        .library(name: "Async Waiter", targets: ["Async Waiter"]),
        .library(name: "Async Semaphore", targets: ["Async Semaphore"]),
        .library(name: "Async Channel", targets: ["Async Channel"]),
        .library(name: "Async Broadcast", targets: ["Async Broadcast"]),
        .library(name: "Async Stream", targets: ["Async Stream"]),
        .library(name: "Async Fanout", targets: ["Async Fanout"]),
        .library(name: "Async Backlog", targets: ["Async Backlog"]),
        .library(name: "Async Shutdown", targets: ["Async Shutdown"]),
    ],
    traits: [
        .trait(name: "Clock", description: "Async Stream: asynchronous streams, over Clock and Sendability; turns on Dictionary and Semaphore", enabledTraits: ["Dictionary", "Semaphore"]),
        .trait(name: "Dictionary", description: "Async Broadcast: a value sent to every subscriber, over Dictionary; turns on Deque", enabledTraits: ["Deque"]),
        .trait(name: "Deque", description: "Async Channel: values handed from one task to another, over Deque; turns on Waiter", enabledTraits: ["Waiter"]),
        .trait(name: "Waiter", description: "Async Waiter: queues of suspended waiters, over Queue"),
        .trait(
            name: "Semaphore",
            description: "Async Semaphore: a counting semaphore, over Either, and Async Backlog, which runs added work at most a bound at once; turns on Waiter",
            enabledTraits: ["Waiter"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/buffer", branch: "main", traits: ["Linear", "Ring", "Sharing"]),
        .package(url: "https://github.com/rule-codes/queue", branch: "main"),
        .package(url: "https://github.com/rule-codes/tagged", branch: "main"),
        .package(url: "https://github.com/rule-codes/memory", branch: "main"),
        .package(url: "https://github.com/rule-codes/lock", branch: "main"),
        .package(url: "https://github.com/rule-codes/storage", branch: "main", traits: ["Generational", "Memory"]),
        .package(url: "https://github.com/rule-codes/store", branch: "main"),
        .package(url: "https://github.com/rule-codes/either", branch: "main"),
        .package(url: "https://github.com/rule-codes/deque", branch: "main"),
        .package(url: "https://github.com/rule-codes/index", branch: "main"),
        .package(url: "https://github.com/rule-codes/ownership", branch: "main"),
        .package(url: "https://github.com/rule-codes/iterator", branch: "main"),
        .package(url: "https://github.com/rule-codes/dictionary", branch: "main"),
        .package(url: "https://github.com/rule-codes/hash-table", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/clock", branch: "main"),
        .package(url: "https://github.com/rule-codes/sendability", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/standard-library-extensions",
            branch: "main"
        ),
    ],
    targets: [
        .target(
            name: "Async Callback",
            dependencies: [
                .target(name: "Async")
            ],
            path: "Sources/Async Callback"
        ),
        .target(
            name: "Async Continuation",
            dependencies: [
                .target(name: "Async")
            ],
            path: "Sources/Async Continuation"
        ),
        .target(
            name: "Async Lifecycle",
            dependencies: [
                .target(name: "Async")
            ],
            path: "Sources/Async Lifecycle"
        ),
        .target(
            name: "Async Precedence",
            dependencies: [
                .target(name: "Async")
            ],
            path: "Sources/Async Precedence"
        ),
        .target(
            name: "Async Promise",
            dependencies: [
                .target(name: "Async Continuation"),
                .product(name: "Lock", package: "lock"),
                .target(name: "Async"),
            ],
            path: "Sources/Async Promise"
        ),
        .target(
            name: "Async Publication",
            dependencies: [
                .product(name: "Lock", package: "lock"),
                .target(name: "Async"),
            ],
            path: "Sources/Async Publication"
        ),
        .target(
            name: "Async",
            dependencies: [
                .product(name: "Cardinal", package: "cardinal")
            ],
            path: "Sources/Async"
        ),
        .testTarget(
            name: "Async Tests",
            dependencies: [
                .target(name: "Async Callback"),
                .target(name: "Async Lifecycle"),
                .target(name: "Async Precedence"),
                .target(name: "Async Promise"),
                .target(name: "Async Publication"),
                .target(name: "Async"),
                .target(name: "Async Test Support"),
            ],
            path: "Tests/Async Tests"
        ),
        .target(
            name: "Async Test Support",
            dependencies: [
                .target(name: "Async")
            ],
            path: "Tests/Support"
        ),
        .target(
            name: "Async Waiter",
            dependencies: [
                .target(name: "Async Continuation"),
                .target(name: "Async"),
                .product(name: "Buffer", package: "buffer"),
                .product(name: "Buffer Ring", package: "buffer"),
                .product(name: "Memory", package: "memory"),
                .product(name: "Queue", package: "queue"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Storage", package: "storage"),
                .product(name: "Buffer Linear", package: "buffer"),
                .product(name: "Buffer Sharing", package: "buffer"),
                .product(name: "Store", package: "store"),
            ],
            path: "Sources/Async Waiter"
        ),
        .testTarget(
            name: "Async Waiter Tests",
            dependencies: [
                .target(name: "Async Continuation"),
                .target(name: "Async Publication"),
                .target(name: "Async"),
                .target(name: "Async Waiter"),
                .product(name: "Queue", package: "queue"),
                .product(name: "Tagged", package: "tagged"),
            ],
            path: "Tests/Async Waiter Tests"
        ),
        .target(
            name: "Async Semaphore",
            dependencies: [
                .target(name: "Async Continuation"),
                .target(name: "Async Lifecycle"),
                .product(name: "Lock", package: "lock"),
                .target(name: "Async Precedence"),
                .target(name: "Async"),
                .target(name: "Async Waiter"),
                .product(name: "Buffer Ring", package: "buffer"),
                .product(name: "Either", package: "either"),
                .product(name: "Memory", package: "memory"),
                .product(name: "Queue", package: "queue"),
                .product(name: "Storage", package: "storage"),
            ],
            path: "Sources/Async Semaphore"
        ),
        .testTarget(
            name: "Async Semaphore Tests",
            dependencies: [
                .target(name: "Async Test Support"),
                .target(name: "Async"),
                .target(name: "Async Continuation"),
                .target(name: "Async Semaphore"),
                .target(name: "Async Waiter"),
                .product(name: "Lock", package: "lock"),
                .product(name: "Queue", package: "queue"),
            ],
            path: "Tests/Async Semaphore Tests"
        ),
        .target(
            name: "Async Channel",
            dependencies: [
                .target(name: "Async"),
                .target(name: "Async Waiter"),
                .product(name: "Buffer", package: "buffer"),
                .product(name: "Buffer Ring", package: "buffer"),
                .product(name: "Deque", package: "deque"),
                .product(name: "Index", package: "index"),
                .product(name: "Iterator", package: "iterator"),
                .product(name: "Lock", package: "lock"),
                .product(name: "Memory", package: "memory"),
                .product(name: "Ownership", package: "ownership"),
                .product(name: "Queue", package: "queue"),
                .product(name: "Storage", package: "storage"),
            ],
            path: "Sources/Async Channel"
        ),
        .testTarget(
            name: "Async Channel Tests",
            dependencies: [
                .target(name: "Async Test Support"),
                .target(name: "Async"),
                .target(name: "Async Channel"),
                .product(name: "Iterator", package: "iterator"),
                .product(name: "Ownership", package: "ownership"),
            ],
            path: "Tests/Async Channel Tests"
        ),
        .target(
            name: "Async Broadcast",
            dependencies: [
                .product(name: "Lock", package: "lock"),
                .target(name: "Async"),
                .target(name: "Async Publication"),
                .product(name: "Buffer", package: "buffer"),
                .product(name: "Buffer Linear", package: "buffer"),
                .product(name: "Buffer Ring", package: "buffer"),
                .product(name: "Deque", package: "deque"),
                .product(name: "Dictionary", package: "dictionary"),
                .product(name: "Dictionary Ordered", package: "dictionary"),
                .product(name: "Hash Table Indexed", package: "hash-table"),
                .product(name: "Index", package: "index"),
                .product(name: "Memory", package: "memory"),
                .product(name: "Queue", package: "queue"),
                .product(name: "Storage", package: "storage"),
                .product(name: "Buffer Sharing", package: "buffer"),
                .product(name: "Store", package: "store"),
            ],
            path: "Sources/Async Broadcast"
        ),
        .testTarget(
            name: "Async Broadcast Tests",
            dependencies: [
                .target(name: "Async Test Support"),
                .target(name: "Async Channel"),
                .target(name: "Async"),
                .target(name: "Async Promise"),
                .target(name: "Async Broadcast"),
                .product(name: "Ownership", package: "ownership"),
            ],
            path: "Tests/Async Broadcast Tests"
        ),
        .target(
            name: "Async Stream",
            dependencies: [
                .target(name: "Async Promise"),
                .target(name: "Async"),
                .target(name: "Async Broadcast"),
                .target(name: "Async Semaphore"),
                .product(name: "Buffer", package: "buffer", condition: .when(traits: ["Clock"])),
                .product(name: "Buffer Ring", package: "buffer", condition: .when(traits: ["Clock"])),
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Clock"])),
                .product(name: "Clock", package: "clock", condition: .when(traits: ["Clock"])),
                .product(name: "Clock Concurrency", package: "clock", condition: .when(traits: ["Clock"])),
                .product(name: "Memory", package: "memory", condition: .when(traits: ["Clock"])),
                .product(name: "Ownership", package: "ownership", condition: .when(traits: ["Clock"])),
                .product(name: "Queue", package: "queue", condition: .when(traits: ["Clock"])),
                .product(name: "Sendability", package: "sendability", condition: .when(traits: ["Clock"])),
                .product(name: "Standard Library Extensions", package: "standard-library-extensions", condition: .when(traits: ["Clock"])),
                .product(name: "Storage", package: "storage", condition: .when(traits: ["Clock"])),
                .product(name: "Buffer Linear", package: "buffer", condition: .when(traits: ["Clock"])),
                .product(name: "Buffer Sharing", package: "buffer", condition: .when(traits: ["Clock"])),
                .product(name: "Store", package: "store", condition: .when(traits: ["Clock"])),
            ],
            path: "Sources/Async Stream"
        ),
        .testTarget(
            name: "Async Stream Tests",
            dependencies: [
                .target(name: "Async Test Support"),
                .target(name: "Async"),
                .target(name: "Async Broadcast"),
                .target(name: "Async Promise"),
                .product(name: "Clock Concurrency", package: "clock", condition: .when(traits: ["Clock"])),
                .target(name: "Async Stream"),
            ],
            path: "Tests/Async Stream Tests"
        ),
        .target(
            name: "Async Backlog",
            dependencies: [
                .target(name: "Async"),
                .target(name: "Async Semaphore"),
                .product(name: "Cardinal", package: "cardinal"),
            ],
            path: "Sources/Async Backlog"
        ),
        .testTarget(
            name: "Async Backlog Tests",
            dependencies: [
                .target(name: "Async"),
                .target(name: "Async Backlog"),
            ],
            path: "Tests/Async Backlog Tests"
        ),
        .target(
            name: "Async Shutdown",
            dependencies: [
                .target(name: "Async"),
                .product(name: "Lock", package: "lock"),
                .product(name: "Ownership", package: "ownership"),
            ],
            path: "Sources/Async Shutdown"
        ),
        .testTarget(
            name: "Async Shutdown Tests",
            dependencies: [
                .target(name: "Async Test Support"),
                .target(name: "Async"),
                .target(name: "Async Shutdown"),
            ],
            path: "Tests/Async Shutdown Tests"
        ),
        .target(
            name: "Async Fanout",
            dependencies: [
                .target(name: "Async")
            ],
            path: "Sources/Async Fanout"
        ),
        .testTarget(
            name: "Async Fanout Tests",
            dependencies: [
                .target(name: "Async Test Support"),
                .target(name: "Async"),
                .target(name: "Async Fanout"),
            ],
            path: "Tests/Async Fanout Tests"
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
