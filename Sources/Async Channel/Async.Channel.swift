#if Deque
    #if !hasFeature(Embedded)

        extension Async {

            public enum Channel<Element: ~Copyable, Failure: Swift::Error> {}
        }

        extension Async.Channel where Element: ~Copyable {

            public static func ends(capacity: Cardinal) -> Ends { Ends(Line(capacity: capacity)) }

            public static func unbounded() -> Ends { Ends(Line(capacity: nil)) }
        }

    #endif
#endif
