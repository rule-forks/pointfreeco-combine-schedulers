#if canImport(Combine) || OpenCombineSchedulers && (os(Linux) || os(Android))
    #if canImport(Combine)
        public import Combine
    #else
        public import OpenCombineShim
    #endif
    import Clock_Concurrency
    import ConcurrencyExtras
    public import Foundation
    import Synchronization

    public final class TestScheduler<SchedulerTimeType: Strideable, SchedulerOptions>:
        // SAFETY: the mutable state is inside `state`'s lock; `minimumTolerance` is a constant.
        // swift-linter:disable:next unconditional unchecked sendable
        // REASON: upstream's API for every time type; its values are stored only inside `state`'s lock.
        Scheduler, @unchecked Sendable
    where SchedulerTimeType.Stride: SchedulerTimeIntervalConvertible {

        // SAFETY: `advance`, `schedule` and a cancellation reach the clock from any thread, synchronously.
        private let state: Mutex<State>
        public let minimumTolerance: SchedulerTimeType.Stride = .zero

        public init(now: SchedulerTimeType) {
            self.state = Mutex(State(now: now, sorted: Clock.Test.Timeline(now: now)))
        }
    }

    extension TestScheduler {
        public var now: SchedulerTimeType {
            self.state.withLock { UncheckedSendable($0.now) }.value
        }

        // SAFETY: the action runs on the thread that advances the scheduler, as upstream's does; nothing else calls it.
        fileprivate struct Scheduled: @unchecked Sendable {
            let date: SchedulerTimeType
            let action: () -> Void
        }

        // SAFETY: a value of this type is reached only inside `state`'s lock.
        fileprivate struct State: @unchecked Sendable {
            var now: SchedulerTimeType
            var sorted: Clock.Test.Timeline<SchedulerTimeType, Scheduled>
            var appended: [(place: Clock.Test.Timeline<SchedulerTimeType, Scheduled>.Place, scheduled: Scheduled)] = []
        }
    }

    extension TestScheduler.State {
        var first: SchedulerTimeType? {
            self.sorted.next ?? self.appended.first?.scheduled.date
        }

        mutating func take(through instant: SchedulerTimeType) -> TestScheduler<SchedulerTimeType, SchedulerOptions>.Scheduled? {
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

        public func advance(by duration: SchedulerTimeType.Stride = .zero) {
            self.advance(to: self.now.advanced(by: duration))
        }

        @MainActor
        public func advance(by duration: SchedulerTimeType.Stride = .zero) async {
            await self.advance(to: self.now.advanced(by: duration))
        }

        public func advance(to instant: SchedulerTimeType) {
            while self.now <= instant {
                guard let next = self.state.withLock({ $0.take(through: instant) }) else { return }
                next.action()
            }
        }

        @MainActor
        public func advance(to instant: SchedulerTimeType) async {
            while self.now <= instant {
                await Task.megaYield()
                guard let next = self.state.withLock({ $0.take(through: instant) }) else { return }
                next.action()
            }
        }

        public func run() {
            while let distance = self.distanceToFirst {
                self.advance(by: distance)
            }
        }

        @MainActor
        public func run() async {
            await Task.megaYield()
            while let distance = self.distanceToFirst {
                await self.advance(by: distance)
            }
        }

        public func schedule(
            after date: SchedulerTimeType,
            interval: SchedulerTimeType.Stride,
            tolerance _: SchedulerTimeType.Stride,
            options _: SchedulerOptions?,
            _ action: @escaping () -> Void
        ) -> any Cancellable {
            let place = self.state.withLock { $0.sorted.reserve() }

            func scheduleAction(for date: SchedulerTimeType) -> () -> Void {
                return { [weak self] in
                    let nextDate = date.advanced(by: interval)
                    let repeated = Scheduled(date: nextDate, action: scheduleAction(for: nextDate))
                    self?.state.withLock { $0.appended.append((place, repeated)) }
                    action()
                }
            }

            let first = Scheduled(date: date, action: scheduleAction(for: date))
            self.state.withLock { $0.appended.append((place, first)) }

            return AnyCancellable { [weak self] in
                _ = self?.state.withLock { state -> [Scheduled] in
                    var removed = state.appended.filter { $0.place == place }.map(\.scheduled)
                    state.appended.removeAll { $0.place == place }
                    if let sorted = state.sorted.remove(place) {
                        removed.append(sorted)
                    }
                    return removed
                }
            }
        }

        public func schedule(
            after date: SchedulerTimeType,
            tolerance _: SchedulerTimeType.Stride,
            options _: SchedulerOptions?,
            _ action: @escaping () -> Void
        ) {
            let scheduled = Scheduled(date: date, action: action)
            self.state.withLock { $0.appended.append(($0.sorted.reserve(), scheduled)) }
        }

        public func schedule(options _: SchedulerOptions?, _ action: @escaping () -> Void) {
            let action = UncheckedSendable(action)
            self.state.withLock {
                $0.appended.append(($0.sorted.reserve(), Scheduled(date: $0.now, action: action.value)))
            }
        }

        private var distanceToFirst: SchedulerTimeType.Stride? {
            self.state.withLock { state in
                UncheckedSendable(state.first.map { state.now.distance(to: $0) })
            }.value
        }
    }
#endif
