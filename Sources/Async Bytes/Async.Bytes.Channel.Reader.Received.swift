#if Bytes
    import Async_Primitive
    import Async_Channel
    import Byte
    import Cardinal
    import Index

    extension Async.Bytes.Channel.Reader {

        enum Received: ~Copyable {
            case unreserved(Async.Bytes.Chunk)
            case reserved(Pending)
        }
    }
#endif
