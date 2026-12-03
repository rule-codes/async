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
        .library(name: "Async Primitive", targets: ["Async Primitive"]),
        .library(name: "Async Callback", targets: ["Async Callback"]),
        .library(name: "Async Cancellation", targets: ["Async Cancellation"]),
        .library(name: "Async Continuation", targets: ["Async Continuation"]),
        .library(name: "Async Demand", targets: ["Async Demand"]),
        .library(name: "Async Lifecycle", targets: ["Async Lifecycle"]),
        .library(name: "Async Precedence", targets: ["Async Precedence"]),
        .library(name: "Async Mutex", targets: ["Async Mutex"]),
        .library(name: "Async Promise", targets: ["Async Promise"]),
        .library(name: "Async Publication", targets: ["Async Publication"]),
        .library(name: "Async Completion", targets: ["Async Completion"]),
        .library(name: "Async Deadline", targets: ["Async Deadline"]),
        .library(name: "Async", targets: ["Async"]),
        .library(name: "Async Waiter", targets: ["Async Waiter"]),
        .library(name: "Async Barrier", targets: ["Async Barrier"]),
        .library(name: "Async Semaphore", targets: ["Async Semaphore"]),
        .library(name: "Async Channel", targets: ["Async Channel"]),
        .library(name: "Async Bridge", targets: ["Async Bridge"]),
        .library(name: "Async Broadcast", targets: ["Async Broadcast"]),
        .library(name: "Async Stream", targets: ["Async Stream"]),
        .library(name: "Async Fanout", targets: ["Async Fanout"]),
        .library(name: "Async Bytes", targets: ["Async Bytes"]),
    ],
    traits: [
        .trait(name: "Clock", description: "Async Stream: asynchronous streams, over Clock and Reference; turns on Dictionary", enabledTraits: ["Dictionary"]),
        .trait(name: "Dictionary", description: "Async Broadcast: a value sent to every subscriber, over Dictionary; turns on Deque", enabledTraits: ["Deque"]),
        .trait(name: "Deque", description: "Async Channel and Async Bridge: channels and bridges, over Deque"),
        .trait(name: "Bytes", description: "Async Bytes: a channel of owned byte chunks, over Byte; turns on Deque", enabledTraits: ["Deque"]),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/buffer", branch: "main", traits: ["Linear", "Ring", "Shared"]),
        .package(url: "https://github.com/rule-codes/queue", branch: "main"),
        .package(url: "https://github.com/rule-codes/tagged", branch: "main"),
        .package(url: "https://github.com/rule-codes/memory", branch: "main"),
        .package(url: "https://github.com/rule-codes/storage", branch: "main", traits: ["Generational", "Memory"]),
        .package(url: "https://github.com/rule-codes/store", branch: "main"),
        .package(url: "https://github.com/rule-codes/either", branch: "main"),
        .package(url: "https://github.com/rule-codes/deque", branch: "main"),
        .package(url: "https://github.com/rule-codes/index", branch: "main"),
        .package(url: "https://github.com/rule-codes/ownership", branch: "main"),
        .package(url: "https://github.com/rule-codes/pair", branch: "main"),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/dictionary", branch: "main"),
        .package(url: "https://github.com/rule-codes/hash-table", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/clock", branch: "main"),
        .package(url: "https://github.com/rule-codes/reference", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/standard-library-extensions",
            branch: "main"
        ),
    ],
    targets: [
        .target(
            name: "Async Primitive",
            dependencies: [],
            path: "Sources/Async Primitive"
        ),
        .target(
            name: "Async Callback",
            dependencies: [
                .target(name: "Async Primitive")
            ],
            path: "Sources/Async Callback"
        ),
        .target(
            name: "Async Cancellation",
            dependencies: [
                .target(name: "Async Mutex"),
                .target(name: "Async Primitive"),
            ],
            path: "Sources/Async Cancellation"
        ),
        .target(
            name: "Async Continuation",
            dependencies: [
                .target(name: "Async Primitive")
            ],
            path: "Sources/Async Continuation"
        ),
        .target(
            name: "Async Demand",
            dependencies: [
                .target(name: "Async Primitive")
            ],
            path: "Sources/Async Demand"
        ),
        .target(
            name: "Async Lifecycle",
            dependencies: [
                .target(name: "Async Primitive")
            ],
            path: "Sources/Async Lifecycle"
        ),
        .target(
            name: "Async Precedence",
            dependencies: [
                .target(name: "Async Primitive")
            ],
            path: "Sources/Async Precedence"
        ),
        .target(
            name: "Async Mutex",
            dependencies: [
                .target(name: "Async Primitive")
            ],
            path: "Sources/Async Mutex",
            swiftSettings: [
                .enableExperimentalFeature("RawLayout")
            ]
        ),
        .target(
            name: "Async Promise",
            dependencies: [
                .target(name: "Async Continuation"),
                .target(name: "Async Mutex"),
                .target(name: "Async Primitive"),
            ],
            path: "Sources/Async Promise"
        ),
        .target(
            name: "Async Publication",
            dependencies: [
                .target(name: "Async Mutex"),
                .target(name: "Async Primitive"),
            ],
            path: "Sources/Async Publication"
        ),
        .target(
            name: "Async Completion",
            dependencies: [
                .target(name: "Async Mutex"),
                .target(name: "Async Primitive"),
            ],
            path: "Sources/Async Completion"
        ),
        .target(
            name: "Async Deadline",
            dependencies: [
                .target(name: "Async Primitive"),
                .target(name: "Async Promise"),
            ],
            path: "Sources/Async Deadline"
        ),
        .target(
            name: "Async",
            dependencies: [
                .target(name: "Async Callback"),
                .target(name: "Async Cancellation"),
                .target(name: "Async Completion"),
                .target(name: "Async Continuation"),
                .target(name: "Async Deadline"),
                .target(name: "Async Demand"),
                .target(name: "Async Lifecycle"),
                .target(name: "Async Mutex"),
                .target(name: "Async Precedence"),
                .target(name: "Async Primitive"),
                .target(name: "Async Promise"),
                .target(name: "Async Publication"),
            ],
            path: "Sources/Async"
        ),
        .testTarget(
            name: "Async Tests",
            dependencies: [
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
                .target(name: "Async Primitive"),
                .product(name: "Buffer", package: "buffer"),
                .product(name: "Buffer Ring", package: "buffer"),
                .product(name: "Memory", package: "memory"),
                .product(name: "Memory Allocator", package: "memory"),
                .product(name: "Memory Allocator Protocol", package: "memory"),
                .product(name: "Queue", package: "queue"),
                .product(name: "Queue Primitive", package: "queue"),
                .product(name: "Tagged", package: "tagged"),
                .product(name: "Storage", package: "storage"),
                .product(name: "Buffer Linear", package: "buffer"),
                .product(name: "Memory Allocator Pool", package: "memory"),
                .product(name: "Memory Pool", package: "memory"),
                .product(name: "Buffer Shared", package: "buffer"),
                .product(name: "Store", package: "store"),
            ],
            path: "Sources/Async Waiter"
        ),
        .testTarget(
            name: "Async Waiter Tests",
            dependencies: [
                .target(name: "Async"),
                .target(name: "Async Waiter"),
                .product(name: "Queue", package: "queue"),
                .product(name: "Queue Primitive", package: "queue"),
                .product(name: "Tagged", package: "tagged"),
            ],
            path: "Tests/Async Waiter Tests"
        ),
        .target(
            name: "Async Barrier",
            dependencies: [
                .target(name: "Async Lifecycle"),
                .target(name: "Async Mutex"),
                .target(name: "Async Primitive"),
                .target(name: "Async Waiter"),
            ],
            path: "Sources/Async Barrier"
        ),
        .testTarget(
            name: "Async Barrier Tests",
            dependencies: [
                .target(name: "Async Test Support"),
                .target(name: "Async"),
                .target(name: "Async Barrier"),
            ],
            path: "Tests/Async Barrier Tests"
        ),
        .target(
            name: "Async Semaphore",
            dependencies: [
                .target(name: "Async Continuation"),
                .target(name: "Async Lifecycle"),
                .target(name: "Async Mutex"),
                .target(name: "Async Precedence"),
                .target(name: "Async Primitive"),
                .target(name: "Async Promise"),
                .target(name: "Async Waiter"),
                .product(name: "Buffer Ring", package: "buffer"),
                .product(name: "Either", package: "either"),
                .product(name: "Memory", package: "memory"),
                .product(name: "Memory Allocator", package: "memory"),
                .product(name: "Memory Allocator Protocol", package: "memory"),
                .product(name: "Queue", package: "queue"),
                .product(name: "Queue Primitive", package: "queue"),
                .product(name: "Storage", package: "storage"),
            ],
            path: "Sources/Async Semaphore"
        ),
        .testTarget(
            name: "Async Semaphore Tests",
            dependencies: [
                .target(name: "Async Test Support"),
                .target(name: "Async"),
                .target(name: "Async Semaphore"),
            ],
            path: "Tests/Async Semaphore Tests"
        ),
        .target(
            name: "Async Channel",
            dependencies: [
                .product(name: "Memory Allocator Protocol", package: "memory"),
                .target(name: "Async Continuation"),
                .target(name: "Async Mutex"),
                .target(name: "Async Primitive"),
                .target(name: "Async Waiter"),
                .product(name: "Buffer", package: "buffer"),
                .product(name: "Buffer Ring", package: "buffer"),
                .product(name: "Deque", package: "deque"),
                .product(name: "Index", package: "index"),
                .product(name: "Memory", package: "memory"),
                .product(name: "Memory Allocator", package: "memory"),
                .product(name: "Ownership", package: "ownership"),
                .product(name: "Pair", package: "pair"),
                .product(name: "Queue", package: "queue"),
                .product(name: "Storage", package: "storage"),
                .product(name: "Buffer Linear", package: "buffer"),
                .product(name: "Memory Allocator Pool", package: "memory"),
                .product(name: "Memory Pool", package: "memory"),
                .product(name: "Buffer Shared", package: "buffer"),
                .product(name: "Store", package: "store"),
            ],
            path: "Sources/Async Channel"
        ),
        .testTarget(
            name: "Async Channel Tests",
            dependencies: [
                .target(name: "Async Test Support"),
                .target(name: "Async"),
                .product(name: "Ownership", package: "ownership"),
                .target(name: "Async Channel"),
                .product(name: "Tagged", package: "tagged"),
                .target(name: "Async Barrier"),
                .product(name: "Deque", package: "deque"),
            ],
            path: "Tests/Async Channel Tests"
        ),
        .target(
            name: "Async Bridge",
            dependencies: [
                .target(name: "Async Mutex"),
                .target(name: "Async Primitive"),
                .product(name: "Buffer", package: "buffer"),
                .product(name: "Buffer Ring", package: "buffer"),
                .product(name: "Deque", package: "deque"),
                .product(name: "Memory", package: "memory"),
                .product(name: "Memory Allocator", package: "memory"),
                .product(name: "Queue", package: "queue"),
                .product(name: "Storage", package: "storage"),
                .product(name: "Buffer Linear", package: "buffer"),
                .product(name: "Memory Allocator Pool", package: "memory"),
                .product(name: "Memory Pool", package: "memory"),
                .product(name: "Buffer Shared", package: "buffer"),
                .product(name: "Store", package: "store"),
            ],
            path: "Sources/Async Bridge"
        ),
        .testTarget(
            name: "Async Bridge Tests",
            dependencies: [
                .target(name: "Async Test Support"),
                .target(name: "Async"),
                .target(name: "Async Bridge"),
            ],
            path: "Tests/Async Bridge Tests"
        ),
        .target(
            name: "Async Broadcast",
            dependencies: [
                .target(name: "Async Mutex"),
                .target(name: "Async Primitive"),
                .target(name: "Async Publication"),
                .product(name: "Buffer", package: "buffer"),
                .product(name: "Buffer Linear", package: "buffer"),
                .product(name: "Buffer Ring", package: "buffer"),
                .product(name: "Deque", package: "deque"),
                .product(name: "Dictionary", package: "dictionary"),
                .product(name: "Dictionary Ordered", package: "dictionary"),
                .product(name: "Hash Indexed Primitive", package: "hash-table"),
                .product(name: "Index", package: "index"),
                .product(name: "Memory", package: "memory"),
                .product(name: "Memory Allocator", package: "memory"),
                .product(name: "Queue", package: "queue"),
                .product(name: "Storage", package: "storage"),
                .product(name: "Memory Allocator Pool", package: "memory"),
                .product(name: "Memory Pool", package: "memory"),
                .product(name: "Buffer Shared", package: "buffer"),
                .product(name: "Store", package: "store"),
            ],
            path: "Sources/Async Broadcast"
        ),
        .testTarget(
            name: "Async Broadcast Tests",
            dependencies: [
                .target(name: "Async Test Support"),
                .target(name: "Async Barrier"),
                .target(name: "Async Channel"),
                .target(name: "Async"),
                .target(name: "Async Broadcast"),
            ],
            path: "Tests/Async Broadcast Tests"
        ),
        .target(
            name: "Async Stream",
            dependencies: [
                .target(name: "Async"),
                .target(name: "Async Broadcast"),
                .target(name: "Async Channel"),
                .target(name: "Async Semaphore"),
                .product(name: "Buffer", package: "buffer"),
                .product(name: "Buffer Ring", package: "buffer"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Clock", package: "clock"),
                .product(name: "Clock Concurrency", package: "clock"),
                .product(name: "Memory", package: "memory"),
                .product(name: "Memory Allocator", package: "memory"),
                .product(name: "Memory Allocator Protocol", package: "memory"),
                .product(name: "Ownership", package: "ownership"),
                .product(name: "Queue", package: "queue"),
                .product(name: "Reference", package: "reference"),
                .product(name: "Standard Library Extensions", package: "standard-library-extensions"),
                .product(name: "Storage", package: "storage"),
                .product(name: "Buffer Linear", package: "buffer"),
                .product(name: "Memory Allocator Pool", package: "memory"),
                .product(name: "Memory Pool", package: "memory"),
                .product(name: "Buffer Shared", package: "buffer"),
                .product(name: "Store", package: "store"),
            ],
            path: "Sources/Async Stream"
        ),
        .testTarget(
            name: "Async Stream Tests",
            dependencies: [
                .target(name: "Async Test Support"),
                .target(name: "Async"),
                .target(name: "Async Barrier"),
                .product(name: "Clock Concurrency", package: "clock"),
                .target(name: "Async Stream"),
            ],
            path: "Tests/Async Stream Tests"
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
        .target(
            name: "Async Bytes",
            dependencies: [
                .target(name: "Async Primitive"),
                .target(name: "Async Channel"),
                .target(name: "Async Semaphore"),
                .product(name: "Buffer", package: "buffer", condition: .when(traits: ["Bytes"])),
                .product(name: "Buffer Linear", package: "buffer", condition: .when(traits: ["Bytes"])),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Bytes"])),
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Bytes"])),
                .product(name: "Index", package: "index", condition: .when(traits: ["Bytes"])),
                .product(name: "Memory", package: "memory", condition: .when(traits: ["Bytes"])),
                .product(name: "Memory Allocator Protocol", package: "memory", condition: .when(traits: ["Bytes"])),
                .product(name: "Pair", package: "pair", condition: .when(traits: ["Bytes"])),
                .product(name: "Standard Library Extensions Span", package: "standard-library-extensions", condition: .when(traits: ["Bytes"])),
                .product(name: "Storage", package: "storage", condition: .when(traits: ["Bytes"])),
            ],
            path: "Sources/Async Bytes"
        ),
        .testTarget(
            name: "Async Bytes Tests",
            dependencies: [
                .target(name: "Async Primitive"),
                .target(name: "Async Bytes"),
                .target(name: "Async Channel"),
                .product(name: "Byte", package: "byte", condition: .when(traits: ["Bytes"])),
                .product(name: "Index", package: "index", condition: .when(traits: ["Bytes"])),
                .product(name: "Pair", package: "pair", condition: .when(traits: ["Bytes"])),
                .product(name: "Standard Library Extensions Span", package: "standard-library-extensions", condition: .when(traits: ["Bytes"])),
            ],
            path: "Tests/Async Bytes Tests"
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
