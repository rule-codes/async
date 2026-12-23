#if Deque
    #if !hasFeature(Embedded)

        extension Async {

            public enum Channel<Element: ~Copyable, Failure: Swift::Error> {}
        }

        extension Async.Channel where Element: ~Copyable {

            public static func ends(capacity: Cardinal) -> Ends { Ends(Line(limit: .count(capacity))) }

            public static func ends(marks: Marks) -> Ends { Ends(Line(limit: .marks(marks))) }

            public static func ends(
                marks: Marks,
                size: @escaping @Sendable (borrowing Element) -> Cardinal
            ) -> Ends {
                Ends(Line(limit: .marks(marks), size: size))
            }

            public static func unbounded() -> Ends { Ends(Line(limit: .none)) }
        }

    #endif
#endif
