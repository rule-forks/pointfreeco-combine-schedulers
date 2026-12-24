#if canImport(Combine) || OpenCombineSchedulers && (os(Linux) || os(Android))
    #if canImport(Combine)
        public import Combine
    #else
        public import OpenCombineShim
    #endif
    public import Foundation

    public struct ImmediateScheduler<SchedulerTimeType: Strideable, SchedulerOptions>: Scheduler
    where SchedulerTimeType.Stride: SchedulerTimeIntervalConvertible {
        public let minimumTolerance: SchedulerTimeType.Stride = .zero
        public let now: SchedulerTimeType

        public init(now: SchedulerTimeType) {
            self.now = now
        }
    }

    extension ImmediateScheduler: Sendable
    where SchedulerTimeType: Sendable, SchedulerTimeType.Stride: Sendable {}

    extension DispatchQueue {
        public static var immediate: ImmediateSchedulerOf<DispatchQueue> {
            ImmediateScheduler(now: DispatchQueue.SchedulerTimeType(DispatchTime(uptimeNanoseconds: 1)))
        }
    }

    extension UIScheduler {
        public static var immediate: ImmediateSchedulerOf<UIScheduler> {
            ImmediateScheduler(now: UIScheduler.SchedulerTimeType(DispatchTime(uptimeNanoseconds: 1)))
        }
    }

    extension OperationQueue {
        public static var immediate: ImmediateSchedulerOf<OperationQueue> {
            ImmediateScheduler(now: OperationQueue.SchedulerTimeType(Date(timeIntervalSince1970: 0)))
        }
    }

    extension RunLoop {
        public static var immediate: ImmediateSchedulerOf<RunLoop> {
            ImmediateScheduler(now: RunLoop.SchedulerTimeType(Date(timeIntervalSince1970: 0)))
        }
    }

    extension AnySchedulerOf<DispatchQueue> {
        public static var immediate: Self {
            DispatchQueue.immediate.eraseToAnyScheduler()
        }
    }

    extension AnySchedulerOf<OperationQueue> {
        public static var immediate: Self {
            OperationQueue.immediate.eraseToAnyScheduler()
        }
    }

    extension AnySchedulerOf<RunLoop> {
        public static var immediate: Self {
            RunLoop.immediate.eraseToAnyScheduler()
        }
    }

    public typealias ImmediateSchedulerOf<Scheduler> = ImmediateScheduler<
        Scheduler.SchedulerTimeType, Scheduler.SchedulerOptions
    > where Scheduler: _CombineScheduler

    extension ImmediateScheduler {

        public func schedule(options _: SchedulerOptions?, _ action: () -> Void) {
            action()
        }

        public func schedule(
            after _: SchedulerTimeType,
            tolerance _: SchedulerTimeType.Stride,
            options _: SchedulerOptions?,
            _ action: () -> Void
        ) {
            action()
        }

        public func schedule(
            after _: SchedulerTimeType,
            interval _: SchedulerTimeType.Stride,
            tolerance _: SchedulerTimeType.Stride,
            options _: SchedulerOptions?,
            _ action: () -> Void
        ) -> any Cancellable {
            action()
            return AnyCancellable {}
        }
    }
#endif
