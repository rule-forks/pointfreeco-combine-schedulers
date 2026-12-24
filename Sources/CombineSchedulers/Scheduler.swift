#if canImport(Combine) || OpenCombineSchedulers && (os(Linux) || os(Android))
    #if canImport(Combine)
        public import Combine
    #else
        public import OpenCombineShim
    #endif
    import ConcurrencyExtras

    extension Scheduler {
        @concurrent
        public func sleep(
            for duration: SchedulerTimeType.Stride,
            tolerance: SchedulerTimeType.Stride = .zero,
            options: SchedulerOptions? = nil
        ) async throws {
            try Task.checkCancellation()
            _ =
                await self
                .timer(interval: duration, tolerance: tolerance, options: options)
                .first { _ in true }
            try Task.checkCancellation()
        }

        @concurrent
        public func sleep(
            until deadline: SchedulerTimeType,
            tolerance: SchedulerTimeType.Stride = .zero,
            options: SchedulerOptions? = nil
        ) async throws {
            try await self.sleep(
                for: self.now.distance(to: deadline),
                tolerance: tolerance,
                options: options
            )
        }

        public func timer(
            interval: SchedulerTimeType.Stride,
            tolerance: SchedulerTimeType.Stride = .zero,
            options: SchedulerOptions? = nil
        ) -> AsyncStream<SchedulerTimeType> {
            @UncheckedSendable var scheduler = self
            return AsyncStream { [$scheduler] continuation in
                let cancellable = UncheckedSendable(
                    self.schedule(
                        after: self.now.advanced(by: interval),
                        interval: interval,
                        tolerance: tolerance,
                        options: options
                    ) {
                        continuation.yield($scheduler.wrappedValue.now)
                    }
                )
                continuation.onTermination = { _ in
                    cancellable.wrappedValue.cancel()
                }
            }
        }

        public func measure(_ work: () throws -> Void) rethrows -> SchedulerTimeType.Stride {
            let start = self.now
            try work()
            return start.distance(to: self.now)
        }
    }
#endif

#if canImport(Combine) && canImport(SwiftUI)
    public import Combine
    public import SwiftUI

    extension Scheduler {
        public func animation(_ animation: Animation? = .default) -> AnySchedulerOf<Self> {
            AnyScheduler(
                minimumTolerance: { self.minimumTolerance },
                now: { self.now },
                scheduleImmediately: { options, action in
                    self.schedule(options: options) {
                        withAnimation(animation, action)
                    }
                },
                delayed: { date, tolerance, options, action in
                    self.schedule(after: date, tolerance: tolerance, options: options) {
                        withAnimation(animation, action)
                    }
                },
                interval: { date, interval, tolerance, options, action in
                    self.schedule(after: date, interval: interval, tolerance: tolerance, options: options) {
                        withAnimation(animation, action)
                    }
                }
            )
        }

        public func transaction(_ transaction: Transaction) -> AnySchedulerOf<Self> {
            AnyScheduler(
                minimumTolerance: { self.minimumTolerance },
                now: { self.now },
                scheduleImmediately: { options, action in
                    self.schedule(options: options) {
                        withTransaction(transaction, action)
                    }
                },
                delayed: { date, tolerance, options, action in
                    self.schedule(after: date, tolerance: tolerance, options: options) {
                        withTransaction(transaction, action)
                    }
                },
                interval: { date, interval, tolerance, options, action in
                    self.schedule(after: date, interval: interval, tolerance: tolerance, options: options) {
                        withTransaction(transaction, action)
                    }
                }
            )
        }
    }
#endif

#if canImport(UIKit) && !os(watchOS) && canImport(Combine)
    public import Combine
    public import UIKit

    extension Scheduler {
        @MainActor
        public func animate(
            withDuration duration: TimeInterval,
            delay: TimeInterval = 0,
            options animationOptions: UIView.AnimationOptions = []
        ) -> AnySchedulerOf<Self> {
            AnyScheduler(
                minimumTolerance: { self.minimumTolerance },
                now: { self.now },
                scheduleImmediately: { options, action in
                    self.schedule(options: options) {
                        UIView.animate(
                            withDuration: duration,
                            delay: delay,
                            options: animationOptions,
                            animations: action
                        )
                    }
                },
                delayed: { date, tolerance, options, action in
                    self.schedule(after: date, tolerance: tolerance, options: options) {
                        UIView.animate(
                            withDuration: duration,
                            delay: delay,
                            options: animationOptions,
                            animations: action
                        )
                    }
                },
                interval: { date, interval, tolerance, options, action in
                    self.schedule(after: date, interval: interval, tolerance: tolerance, options: options) {
                        UIView.animate(
                            withDuration: duration,
                            delay: delay,
                            options: animationOptions,
                            animations: action
                        )
                    }
                }
            )
        }

        @MainActor
        public func animate(
            withDuration duration: TimeInterval,
            delay: TimeInterval = 0,
            usingSpringWithDamping dampingRatio: CGFloat,
            initialSpringVelocity velocity: CGFloat,
            options animationOptions: UIView.AnimationOptions
        ) -> AnySchedulerOf<Self> {
            AnyScheduler(
                minimumTolerance: { self.minimumTolerance },
                now: { self.now },
                scheduleImmediately: { options, action in
                    self.schedule(options: options) {
                        UIView.animate(
                            withDuration: duration,
                            delay: delay,
                            usingSpringWithDamping: dampingRatio,
                            initialSpringVelocity: velocity,
                            options: animationOptions,
                            animations: action
                        )
                    }
                },
                delayed: { date, tolerance, options, action in
                    self.schedule(after: date, tolerance: tolerance, options: options) {
                        UIView.animate(
                            withDuration: duration,
                            delay: delay,
                            usingSpringWithDamping: dampingRatio,
                            initialSpringVelocity: velocity,
                            options: animationOptions,
                            animations: action
                        )
                    }
                },
                interval: { date, interval, tolerance, options, action in
                    self.schedule(after: date, interval: interval, tolerance: tolerance, options: options) {
                        UIView.animate(
                            withDuration: duration,
                            delay: delay,
                            usingSpringWithDamping: dampingRatio,
                            initialSpringVelocity: velocity,
                            options: animationOptions,
                            animations: action
                        )
                    }
                }
            )
        }
    }
#endif
