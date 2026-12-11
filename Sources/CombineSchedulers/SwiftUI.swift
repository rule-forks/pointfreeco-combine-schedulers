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
