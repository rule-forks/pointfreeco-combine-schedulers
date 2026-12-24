#if canImport(Combine) || OpenCombineSchedulers && (os(Linux) || os(Android))
    #if canImport(Combine)
        public import Combine
    #else
        public import OpenCombineShim
    #endif
    public import Foundation

    extension Scheduler
    where
        SchedulerTimeType == DispatchQueue.SchedulerTimeType,
        SchedulerOptions == DispatchQueue.SchedulerOptions
    {
        @available(*, deprecated, renamed: "immediate")
        public static var immediateScheduler: ImmediateSchedulerOf<Self> {
            ImmediateScheduler(now: SchedulerTimeType(DispatchTime(uptimeNanoseconds: 1)))
        }
    }

    extension Scheduler
    where
        SchedulerTimeType == RunLoop.SchedulerTimeType,
        SchedulerOptions == RunLoop.SchedulerOptions
    {
        @available(*, deprecated, renamed: "immediate")
        public static var immediateScheduler: ImmediateSchedulerOf<Self> {
            ImmediateScheduler(now: SchedulerTimeType(Date(timeIntervalSince1970: 0)))
        }
    }

    extension Scheduler
    where
        SchedulerTimeType == OperationQueue.SchedulerTimeType,
        SchedulerOptions == OperationQueue.SchedulerOptions
    {
        @available(*, deprecated, renamed: "immediate")
        public static var immediateScheduler: ImmediateSchedulerOf<Self> {
            ImmediateScheduler(now: SchedulerTimeType(Date(timeIntervalSince1970: 0)))
        }
    }

    extension Scheduler
    where
        SchedulerTimeType == DispatchQueue.SchedulerTimeType,
        SchedulerOptions == DispatchQueue.SchedulerOptions
    {
        @available(*, deprecated, renamed: "test")
        public static var testScheduler: TestSchedulerOf<Self> {
            TestScheduler(now: SchedulerTimeType(DispatchTime(uptimeNanoseconds: 1)))
        }
    }

    extension Scheduler
    where
        SchedulerTimeType == OperationQueue.SchedulerTimeType,
        SchedulerOptions == OperationQueue.SchedulerOptions
    {
        @available(*, deprecated, renamed: "test")
        public static var testScheduler: TestSchedulerOf<Self> {
            TestScheduler(now: SchedulerTimeType(Date(timeIntervalSince1970: 0)))
        }
    }

    extension Scheduler
    where
        SchedulerTimeType == RunLoop.SchedulerTimeType,
        SchedulerOptions == RunLoop.SchedulerOptions
    {
        @available(*, deprecated, renamed: "test")
        public static var testScheduler: TestSchedulerOf<Self> {
            TestScheduler(now: SchedulerTimeType(Date(timeIntervalSince1970: 0)))
        }
    }
#endif
