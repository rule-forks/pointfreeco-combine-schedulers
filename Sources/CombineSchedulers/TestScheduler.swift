#if canImport(Combine) || OpenCombineSchedulers
    #if canImport(Combine)
        public import Combine
    #else
        public import OpenCombineShim
    #endif
    import Clock_Concurrency
    import ConcurrencyExtras
    public import Foundation

    public final class TestScheduler<SchedulerTimeType: Strideable, SchedulerOptions>:
        Scheduler, @unchecked Sendable
    where SchedulerTimeType.Stride: SchedulerTimeIntervalConvertible {

        private let lock = NSRecursiveLock()
        public let minimumTolerance: SchedulerTimeType.Stride = .zero
        public private(set) var now: SchedulerTimeType
        private var sorted: Clock.Test.Timeline<SchedulerTimeType, Scheduled>
        private var appended: [(place: Clock.Test.Timeline<SchedulerTimeType, Scheduled>.Place, scheduled: Scheduled)] = []

        public init(now: SchedulerTimeType) {
            self.now = now
            self.sorted = Clock.Test.Timeline(now: now)
        }
    }

    extension DispatchQueue {
        public static var test: TestSchedulerOf<DispatchQueue> {
            TestScheduler(now: DispatchQueue.SchedulerTimeType(DispatchTime(uptimeNanoseconds: 1)))
        }
    }

    extension UIScheduler {
        public static var test: TestSchedulerOf<Self> {
            TestScheduler(now: UIScheduler.SchedulerTimeType(DispatchTime(uptimeNanoseconds: 1)))
        }
    }

    extension OperationQueue {
        public static var test: TestSchedulerOf<OperationQueue> {
            TestScheduler(now: OperationQueue.SchedulerTimeType(Date(timeIntervalSince1970: 0)))
        }
    }

    extension RunLoop {
        public static var test: TestSchedulerOf<RunLoop> {
            TestScheduler(now: RunLoop.SchedulerTimeType(Date(timeIntervalSince1970: 0)))
        }
    }

    public typealias TestSchedulerOf<Scheduler> = TestScheduler<
        Scheduler.SchedulerTimeType, Scheduler.SchedulerOptions
    > where Scheduler: _CombineScheduler

    extension TestScheduler {

        private typealias Scheduled = (date: SchedulerTimeType, action: () -> Void)

        public func advance(by duration: SchedulerTimeType.Stride = .zero) {
            self.advance(to: self.now.advanced(by: duration))
        }

        @MainActor
        public func advance(by duration: SchedulerTimeType.Stride = .zero) async {
            await self.advance(to: self.now.advanced(by: duration))
        }

        public func advance(to instant: SchedulerTimeType) {
            while self.lock.sync(operation: { self.now }) <= instant {
                guard let next = self.lock.sync(operation: { self.take(through: instant) }) else { return }
                next.action()
            }
        }

        @MainActor
        public func advance(to instant: SchedulerTimeType) async {
            while self.lock.sync(operation: { self.now }) <= instant {
                await Task.megaYield()
                guard let next = self.lock.sync(operation: { self.take(through: instant) }) else { return }
                next.action()
            }
        }

        public func run() {
            while let date = self.lock.sync(operation: { self.first }) {
                self.advance(by: self.lock.sync { self.now.distance(to: date) })
            }
        }

        @MainActor
        public func run() async {
            await Task.megaYield()
            while let date = self.lock.sync(operation: { self.first }) {
                await self.advance(by: self.lock.sync { self.now.distance(to: date) })
            }
        }

        public func schedule(
            after date: SchedulerTimeType,
            interval: SchedulerTimeType.Stride,
            tolerance _: SchedulerTimeType.Stride,
            options _: SchedulerOptions?,
            _ action: @escaping () -> Void
        ) -> any Cancellable {
            let place = self.lock.sync { self.sorted.reserve() }

            func scheduleAction(for date: SchedulerTimeType) -> () -> Void {
                return { [weak self] in
                    let nextDate = date.advanced(by: interval)
                    self?.lock.sync {
                        self?.appended.append((place, (nextDate, scheduleAction(for: nextDate))))
                    }
                    action()
                }
            }

            self.lock.sync { self.appended.append((place, (date, scheduleAction(for: date)))) }

            return AnyCancellable { [weak self] in
                self?.lock.sync {
                    self?.sorted.remove(place)
                    self?.appended.removeAll(where: { $0.place == place })
                }
            }
        }

        public func schedule(
            after date: SchedulerTimeType,
            tolerance _: SchedulerTimeType.Stride,
            options _: SchedulerOptions?,
            _ action: @escaping () -> Void
        ) {
            self.lock.sync { self.appended.append((self.sorted.reserve(), (date, action))) }
        }

        public func schedule(options _: SchedulerOptions?, _ action: @escaping () -> Void) {
            self.lock.sync { self.appended.append((self.sorted.reserve(), (self.now, action))) }
        }

        private var first: SchedulerTimeType? {
            self.sorted.next ?? self.appended.first?.scheduled.date
        }

        private func take(through instant: SchedulerTimeType) -> Scheduled? {
            for (place, scheduled) in self.appended {
                self.sorted.insert(scheduled, at: scheduled.date, place: place)
            }
            self.appended.removeAll()
            guard let next = self.sorted.advance(to: instant) else {
                self.now = instant
                return nil
            }
            self.now = next.date
            return next
        }
    }
#endif
