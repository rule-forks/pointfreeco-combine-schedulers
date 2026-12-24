#if canImport(Combine) || OpenCombineSchedulers && (os(Linux) || os(Android))
    #if canImport(Combine)
        public import Combine
    #else
        public import OpenCombineShim
    #endif
    public import Foundation
    import IssueReporting

    public struct UnimplementedScheduler<SchedulerTimeType, SchedulerOptions>: Scheduler
    where
        SchedulerTimeType: Strideable,
        SchedulerTimeType.Stride: SchedulerTimeIntervalConvertible
    {

        public let prefix: String
        private let _minimumTolerance: SchedulerTimeType.Stride = .zero
        private let _now: SchedulerTimeType

        public init(_ prefix: String = "", now: SchedulerTimeType) {
            self._now = now
            self.prefix = prefix
        }
    }

    extension UnimplementedScheduler: Sendable
    where SchedulerTimeType: Sendable, SchedulerTimeType.Stride: Sendable {}

    extension DispatchQueue {
        public static var unimplemented: UnimplementedSchedulerOf<DispatchQueue> {
            Self.unimplemented("DispatchQueue")
        }

        public static func unimplemented(_ prefix: String) -> UnimplementedSchedulerOf<DispatchQueue> {
            UnimplementedScheduler(
                prefix,
                now: DispatchQueue.SchedulerTimeType(DispatchTime(uptimeNanoseconds: 1))
            )
        }
    }

    extension OperationQueue {
        public static var unimplemented: UnimplementedSchedulerOf<OperationQueue> {
            Self.unimplemented("OperationQueue")
        }

        public static func unimplemented(_ prefix: String) -> UnimplementedSchedulerOf<OperationQueue> {
            UnimplementedScheduler(
                prefix,
                now: OperationQueue.SchedulerTimeType(Date(timeIntervalSince1970: 0))
            )
        }
    }

    extension RunLoop {
        public static var unimplemented: UnimplementedSchedulerOf<RunLoop> {
            Self.unimplemented("RunLoop")
        }

        public static func unimplemented(_ prefix: String) -> UnimplementedSchedulerOf<RunLoop> {
            UnimplementedScheduler(
                prefix,
                now: RunLoop.SchedulerTimeType(Date(timeIntervalSince1970: 0))
            )
        }
    }

    extension AnySchedulerOf<DispatchQueue> {
        public static var unimplemented: Self {
            DispatchQueue.unimplemented.eraseToAnyScheduler()
        }

        public static func unimplemented(_ prefix: String) -> Self {
            DispatchQueue.unimplemented(prefix).eraseToAnyScheduler()
        }
    }

    extension AnySchedulerOf<OperationQueue> {
        public static var unimplemented: Self {
            OperationQueue.unimplemented.eraseToAnyScheduler()
        }

        public static func unimplemented(_ prefix: String) -> Self {
            OperationQueue.unimplemented(prefix).eraseToAnyScheduler()
        }
    }

    extension AnySchedulerOf<RunLoop> {
        public static var unimplemented: Self {
            RunLoop.unimplemented.eraseToAnyScheduler()
        }

        public static func unimplemented(_ prefix: String) -> Self {
            RunLoop.unimplemented(prefix).eraseToAnyScheduler()
        }
    }

    public typealias UnimplementedSchedulerOf<Scheduler> = UnimplementedScheduler<
        Scheduler.SchedulerTimeType, Scheduler.SchedulerOptions
    > where Scheduler: _CombineScheduler

    extension UnimplementedScheduler {
        public var minimumTolerance: SchedulerTimeType.Stride {
            reportIssue(
                """
                \(self.prefix.isEmpty ? "" : "\(self.prefix) - ")\
                An unimplemented scheduler was asked its minimum tolerance.
                """
            )
            return self._minimumTolerance
        }

        public var now: SchedulerTimeType {
            reportIssue(
                """
                \(self.prefix.isEmpty ? "" : "\(self.prefix) - ")\
                An unimplemented scheduler was asked the current time.
                """
            )
            return self._now
        }

        public func schedule(options _: SchedulerOptions?, _ action: () -> Void) {
            reportIssue(
                """
                \(self.prefix.isEmpty ? "" : "\(self.prefix) - ")\
                An unimplemented scheduler scheduled an action to run immediately.
                """
            )
            action()
        }

        public func schedule(
            after _: SchedulerTimeType,
            tolerance _: SchedulerTimeType.Stride,
            options _: SchedulerOptions?,
            _ action: () -> Void
        ) {
            reportIssue(
                """
                \(self.prefix.isEmpty ? "" : "\(self.prefix) - ")\
                An unimplemented scheduler scheduled an action to run later.
                """
            )
            action()
        }

        public func schedule(
            after _: SchedulerTimeType,
            interval _: SchedulerTimeType.Stride,
            tolerance _: SchedulerTimeType.Stride,
            options _: SchedulerOptions?,
            _ action: () -> Void
        ) -> any Cancellable {
            reportIssue(
                """
                \(self.prefix.isEmpty ? "" : "\(self.prefix) - ")\
                An unimplemented scheduler scheduled an action to run on a timer.
                """
            )
            action()
            return AnyCancellable {}
        }
    }
#endif
