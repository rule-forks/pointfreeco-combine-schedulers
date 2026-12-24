#if canImport(Combine) || OpenCombineSchedulers && (os(Linux) || os(Android))
    #if canImport(Combine)
        public import Combine
    #else
        public import OpenCombineShim
    #endif
    public import Dispatch

    public struct UIScheduler: Scheduler, Sendable {

        private init() {
            DispatchQueue.main.setSpecific(key: key, value: value)
        }
    }

    private let key = DispatchSpecificKey<UInt8>()
    private let value: UInt8 = 0

    extension UIScheduler {
        public typealias SchedulerOptions = Never
        public typealias SchedulerTimeType = DispatchQueue.SchedulerTimeType

        public static let shared = Self()

        public var now: SchedulerTimeType { DispatchQueue.main.now }
        public var minimumTolerance: SchedulerTimeType.Stride { DispatchQueue.main.minimumTolerance }

        public func schedule(options: SchedulerOptions? = nil, _ action: @escaping () -> Void) {
            if DispatchQueue.getSpecific(key: key) == value {
                action()
            } else {
                DispatchQueue.main.schedule(action)
            }
        }

        public func schedule(
            after date: SchedulerTimeType,
            tolerance: SchedulerTimeType.Stride,
            options: SchedulerOptions? = nil,
            _ action: @escaping () -> Void
        ) {
            DispatchQueue.main.schedule(after: date, tolerance: tolerance, options: nil, action)
        }

        public func schedule(
            after date: SchedulerTimeType,
            interval: SchedulerTimeType.Stride,
            tolerance: SchedulerTimeType.Stride,
            options: SchedulerOptions? = nil,
            _ action: @escaping () -> Void
        ) -> any Cancellable {
            DispatchQueue.main.schedule(
                after: date,
                interval: interval,
                tolerance: tolerance,
                options: nil,
                action
            )
        }
    }
#endif
