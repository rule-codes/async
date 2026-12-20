#if Clock
    import Async
    import Clock_Concurrency
    import Ownership

    extension Async.Stream.Pull {

        enum Step {
            case done(Outcome)
            case wait(generation: Int)
        }
    }
#endif
