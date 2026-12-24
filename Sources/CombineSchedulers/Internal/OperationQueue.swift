#if canImport(Combine) || OpenCombineSchedulers && (os(Linux) || os(Android))
    #if canImport(Combine)
        import Combine
    #else
        public import OpenCombineShim
    #endif
    public import Foundation

    extension OperationQueue {
        @available(iOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(macOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(tvOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(watchOS, deprecated: 9999.0, renamed: "unimplemented")
        public static var failing: UnimplementedSchedulerOf<OperationQueue> { Self.unimplemented }

        @available(iOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(macOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(tvOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(watchOS, deprecated: 9999.0, renamed: "unimplemented")
        public static func failing(_ prefix: String) -> UnimplementedSchedulerOf<OperationQueue> {
            Self.unimplemented(prefix)
        }
    }
#endif
