#if canImport(Combine) || OpenCombineSchedulers && (os(Linux) || os(Android))
    #if canImport(Combine)
        public import Combine
    #else
        public import OpenCombineShim
    #endif
    public import Foundation

    public struct AnyScheduler<
        SchedulerTimeType: Strideable,
        SchedulerOptions
        // SAFETY: every stored closure is a `let`; `init` does not ask for `@Sendable`, as upstream, so the caller vouches.
        // swift-linter:disable:next unconditional unchecked sendable
        // REASON: upstream's API for every parameter; only closures are stored, no value of either type.
    >: Scheduler, @unchecked Sendable
    where SchedulerTimeType.Stride: SchedulerTimeIntervalConvertible {
        private let _minimumTolerance: () -> SchedulerTimeType.Stride
        private let _now: () -> SchedulerTimeType
        private let _scheduleAfterIntervalToleranceOptionsAction:
            (
                SchedulerTimeType,
                SchedulerTimeType.Stride,
                SchedulerTimeType.Stride,
                SchedulerOptions?,
                @escaping () -> Void
            ) -> any Cancellable
        private let _scheduleAfterToleranceOptionsAction:
            (
                SchedulerTimeType,
                SchedulerTimeType.Stride,
                SchedulerOptions?,
                @escaping () -> Void
            ) -> Void
        private let _scheduleOptionsAction: (SchedulerOptions?, @escaping () -> Void) -> Void

        public init(
            minimumTolerance: @escaping () -> SchedulerTimeType.Stride,
            now: @escaping () -> SchedulerTimeType,
            scheduleImmediately: @escaping (SchedulerOptions?, @escaping () -> Void) -> Void,
            delayed:
                @escaping (
                    SchedulerTimeType, SchedulerTimeType.Stride, SchedulerOptions?, @escaping () -> Void
                ) -> Void,
            interval:
                @escaping (
                    SchedulerTimeType, SchedulerTimeType.Stride, SchedulerTimeType.Stride, SchedulerOptions?,
                    @escaping () -> Void
                ) -> any Cancellable
        ) {
            self._minimumTolerance = minimumTolerance
            self._now = now
            self._scheduleOptionsAction = scheduleImmediately
            self._scheduleAfterToleranceOptionsAction = delayed
            self._scheduleAfterIntervalToleranceOptionsAction = interval
        }

        public init<S: Scheduler<SchedulerTimeType>>(
            _ scheduler: S
        ) where S.SchedulerOptions == SchedulerOptions {
            self._now = { scheduler.now }
            self._minimumTolerance = { scheduler.minimumTolerance }
            self._scheduleAfterToleranceOptionsAction = scheduler.schedule
            self._scheduleAfterIntervalToleranceOptionsAction = scheduler.schedule
            self._scheduleOptionsAction = scheduler.schedule
        }
    }

    public typealias AnySchedulerOf<Scheduler> = AnyScheduler<
        Scheduler.SchedulerTimeType, Scheduler.SchedulerOptions
    > where Scheduler: _CombineScheduler

    extension Scheduler {
        public func eraseToAnyScheduler() -> AnyScheduler<SchedulerTimeType, SchedulerOptions> {
            AnyScheduler(self)
        }
    }

    extension AnySchedulerOf<DispatchQueue> {
        public static var main: Self {
            DispatchQueue.main.eraseToAnyScheduler()
        }

        public static func global(qos: DispatchQoS.QoSClass = .default) -> Self {
            DispatchQueue.global(qos: qos).eraseToAnyScheduler()
        }
    }

    extension AnyScheduler
    where
        SchedulerTimeType == OperationQueue.SchedulerTimeType,
        SchedulerOptions == OperationQueue.SchedulerOptions
    {
        public static var main: Self {
            OperationQueue.main.eraseToAnyScheduler()
        }
    }

    extension AnyScheduler
    where
        SchedulerTimeType == RunLoop.SchedulerTimeType,
        SchedulerOptions == RunLoop.SchedulerOptions
    {
        public static var main: Self {
            RunLoop.main.eraseToAnyScheduler()
        }
    }

    extension AnyScheduler
    where
        SchedulerTimeType == DispatchQueue.SchedulerTimeType,
        SchedulerOptions == Never
    {
        public static var shared: Self {
            UIScheduler.shared.eraseToAnyScheduler()
        }
    }

    extension AnyScheduler {

        public var minimumTolerance: SchedulerTimeType.Stride { self._minimumTolerance() }

        public var now: SchedulerTimeType { self._now() }

        public func schedule(
            after date: SchedulerTimeType,
            tolerance: SchedulerTimeType.Stride,
            options: SchedulerOptions?,
            _ action: @escaping () -> Void
        ) {
            self._scheduleAfterToleranceOptionsAction(date, tolerance, options, action)
        }

        public func schedule(
            after date: SchedulerTimeType,
            interval: SchedulerTimeType.Stride,
            tolerance: SchedulerTimeType.Stride,
            options: SchedulerOptions?,
            _ action: @escaping () -> Void
        ) -> any Cancellable {
            self._scheduleAfterIntervalToleranceOptionsAction(
                date,
                interval,
                tolerance,
                options,
                action
            )
        }

        public func schedule(
            options: SchedulerOptions?,
            _ action: @escaping () -> Void
        ) {
            self._scheduleOptionsAction(options, action)
        }
    }
#endif
