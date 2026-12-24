#if canImport(Combine) || OpenCombineSchedulers && (os(Linux) || os(Android))
    #if canImport(Combine)
        import Combine
    #else
        public import OpenCombineShim
    #endif
    public import Foundation

    @available(iOS, deprecated: 9999.0, renamed: "UnimplementedScheduler")
    @available(macOS, deprecated: 9999.0, renamed: "UnimplementedScheduler")
    @available(tvOS, deprecated: 9999.0, renamed: "UnimplementedScheduler")
    @available(watchOS, deprecated: 9999.0, renamed: "UnimplementedScheduler")
    public typealias FailingScheduler = UnimplementedScheduler

    @available(iOS, deprecated: 9999.0, renamed: "UnimplementedSchedulerOf")
    @available(macOS, deprecated: 9999.0, renamed: "UnimplementedSchedulerOf")
    @available(tvOS, deprecated: 9999.0, renamed: "UnimplementedSchedulerOf")
    @available(watchOS, deprecated: 9999.0, renamed: "UnimplementedSchedulerOf")
    public typealias FailingSchedulerOf = UnimplementedSchedulerOf

    extension AnyScheduler
    where
        SchedulerTimeType == DispatchQueue.SchedulerTimeType,
        SchedulerOptions == DispatchQueue.SchedulerOptions
    {
        @available(iOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(macOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(tvOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(watchOS, deprecated: 9999.0, renamed: "unimplemented")
        public static var failing: Self { Self.unimplemented }

        @available(iOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(macOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(tvOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(watchOS, deprecated: 9999.0, renamed: "unimplemented")
        public static func failing(_ prefix: String) -> Self { Self.unimplemented(prefix) }
    }

    extension AnyScheduler
    where
        SchedulerTimeType == OperationQueue.SchedulerTimeType,
        SchedulerOptions == OperationQueue.SchedulerOptions
    {
        @available(iOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(macOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(tvOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(watchOS, deprecated: 9999.0, renamed: "unimplemented")
        public static var failing: Self { Self.unimplemented }

        @available(iOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(macOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(tvOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(watchOS, deprecated: 9999.0, renamed: "unimplemented")
        public static func failing(_ prefix: String) -> Self { Self.unimplemented(prefix) }
    }

    extension AnyScheduler
    where
        SchedulerTimeType == RunLoop.SchedulerTimeType,
        SchedulerOptions == RunLoop.SchedulerOptions
    {
        @available(iOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(macOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(tvOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(watchOS, deprecated: 9999.0, renamed: "unimplemented")
        public static var failing: Self { Self.unimplemented }

        @available(iOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(macOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(tvOS, deprecated: 9999.0, renamed: "unimplemented")
        @available(watchOS, deprecated: 9999.0, renamed: "unimplemented")
        public static func failing(_ prefix: String) -> Self { Self.unimplemented(prefix) }
    }
#endif
