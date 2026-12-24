#if canImport(Combine) || OpenCombineSchedulers && (os(Linux) || os(Android))
    #if canImport(Combine)
        import Combine
    #else
        public import OpenCombineShim
    #endif
    public import Foundation

    extension RunLoop {
        @available(iOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(macOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(tvOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(watchOS, deprecated: 9999.0, renamed: "unimplemented")
        public static var failing: UnimplementedSchedulerOf<RunLoop> { Self.unimplemented }

        @available(iOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(macOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(tvOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(watchOS, deprecated: 9999.0, renamed: "unimplemented")
        public static func failing(_ prefix: String) -> UnimplementedSchedulerOf<RunLoop> {
            Self.unimplemented(prefix)
        }
    }
#endif
