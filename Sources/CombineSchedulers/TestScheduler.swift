#if canImport(Combine)
    public import Combine
    import Clock_Concurrency
    import ConcurrencyExtras
    public import Foundation
    import Lock

    /// A scheduler whose current time and execution can be controlled in a deterministic manner.
    ///
    /// This scheduler is useful for testing how the flow of time effects publishers that use
    /// asynchronous operators, such as `debounce`, `throttle`, `delay`, `timeout`, `receive(on:)`,
    /// `subscribe(on:)` and more.
    ///
    /// For example, consider the following `race` operator that runs two futures in parallel, but
    /// only emits the first one that completes:
    ///
    /// ```swift
    /// func race<Output, Failure: Error>(
    ///   _ first: Future<Output, Failure>,
    ///   _ second: Future<Output, Failure>
    /// ) -> AnyPublisher<Output, Failure> {
    ///   first
    ///     .merge(with: second)
    ///     .prefix(1)
    ///     .eraseToAnyPublisher()
    /// }
    /// ```
    ///
    /// Although this publisher is quite simple we may still want to write some tests for it.
    ///
    /// To do this we can create a test scheduler and create two futures, one that emits after a
    /// second and one that emits after two seconds:
    ///
    /// ```swift
    /// let scheduler = DispatchQueue.test
    /// let first = Future<Int, Never> { callback in
    ///   scheduler.schedule(after: scheduler.now.advanced(by: 1)) { callback(.success(1)) }
    /// }
    /// let second = Future<Int, Never> { callback in
    ///   scheduler.schedule(after: scheduler.now.advanced(by: 2)) { callback(.success(2)) }
    /// }
    /// ```
    ///
    /// And then we can race these futures and collect their emissions into an array:
    ///
    /// ```swift
    /// var output: [Int] = []
    /// let cancellable = race(first, second).sink { output.append($0) }
    /// ```
    ///
    /// And then we can deterministically move time forward in the scheduler to see how the publisher
    /// emits. We can start by moving time forward by one second:
    ///
    /// ```swift
    /// scheduler.advance(by: 1)
    /// XCTAssertEqual(output, [1])
    /// ```
    ///
    /// This proves that we get the first emission from the publisher since one second of time has
    /// passed. If we further advance by one more second we can prove that we do not get anymore
    /// emissions:
    ///
    /// ```swift
    /// scheduler.advance(by: 1)
    /// XCTAssertEqual(output, [1])
    /// ```
    ///
    /// This is a very simple example of how to control the flow of time with the test scheduler,
    /// but this technique can be used to test any publisher that involves Combine's asynchronous
    /// operations.
    ///
    public final class TestScheduler<SchedulerTimeType: Strideable, SchedulerOptions>:
        Scheduler, @unchecked Sendable
    where SchedulerTimeType.Stride: SchedulerTimeIntervalConvertible {

        private typealias Timeline = Clock.Test.Timeline<SchedulerTimeType, () -> Void>

        // SAFETY: the timeline, with the actions that wait on it, is read and written only inside the lock. An action
        // runs outside it, on the thread that advances the scheduler.
        private let timeline: Lock<Timeline>
        public let minimumTolerance: SchedulerTimeType.Stride = .zero

        public var now: SchedulerTimeType {
            unsafe self.timeline.withLockUnchecked { $0.now }
        }

        /// Creates a test scheduler with the given date.
        ///
        /// - Parameter now: The current date of the test scheduler.
        public init(now: SchedulerTimeType) {
            nonisolated(unsafe) let timeline = Timeline(now: now)
            unsafe self.timeline = Lock(timeline)
        }

        /// Advances the scheduler by the given stride.
        ///
        /// - Parameter duration: A stride. By default this argument is `.zero`, which does not advance
        ///   the scheduler's time but does cause the scheduler to execute any units of work that are
        ///   waiting to be performed for right now.
        public func advance(by duration: SchedulerTimeType.Stride = .zero) {
            self.advance(to: self.now.advanced(by: duration))
        }

        /// Advances the scheduler by the given stride.
        ///
        /// - Parameter duration: A stride. By default this argument is `.zero`, which does not advance
        ///   the scheduler's time but does cause the scheduler to execute any units of work that are
        ///   waiting to be performed for right now.
        @MainActor
        public func advance(by duration: SchedulerTimeType.Stride = .zero) async {
            await self.advance(to: self.now.advanced(by: duration))
        }

        /// Advances the scheduler to the given instant.
        ///
        /// - Parameter instant: An instant in time to advance to.
        public func advance(to instant: SchedulerTimeType) {
            while let action = self.next(through: instant) {
                action()
            }
        }

        /// Advances the scheduler to the given instant.
        ///
        /// - Parameter instant: An instant in time to advance to.
        @MainActor
        public func advance(to instant: SchedulerTimeType) async {
            while self.now <= instant {
                await Task.megaYield()
                guard let action = self.next(through: instant) else { return }
                action()
            }
        }

        /// Runs the scheduler until it has no scheduled items left.
        ///
        /// This method is useful for proving exhaustively that your publisher eventually completes
        /// and does not run forever. For example, the following code will run an infinite loop forever
        /// because the timer never finishes:
        ///
        /// ```swift
        /// let scheduler = DispatchQueue.test
        /// Publishers.Timer(every: .seconds(1), scheduler: scheduler)
        ///   .autoconnect()
        ///   .sink { _ in print($0) }
        ///   .store(in: &cancellables)
        ///
        /// scheduler.run() // Will never complete
        /// ```
        ///
        /// If you wanted to make sure that this publisher eventually completes you would need to
        /// chain on another operator that completes it when a certain condition is met. This can be
        /// done in many ways, such as using `prefix`:
        ///
        /// ```swift
        /// let scheduler = DispatchQueue.test
        /// Publishers.Timer(every: .seconds(1), scheduler: scheduler)
        ///   .autoconnect()
        ///   .prefix(3)
        ///   .sink { _ in print($0) }
        ///   .store(in: &cancellables)
        ///
        /// scheduler.run() // Prints 3 times and completes.
        /// ```
        public func run() {
            while let date = self.next {
                self.advance(to: max(date, self.now))
            }
        }

        /// Runs the scheduler until it has no scheduled items left.
        ///
        /// See ``run()-1vdeq`` for the synchronous version of this method.
        @MainActor
        public func run() async {
            await Task.megaYield()
            while let date = self.next {
                await self.advance(to: max(date, self.now))
            }
        }

        public func schedule(
            after date: SchedulerTimeType,
            interval: SchedulerTimeType.Stride,
            tolerance _: SchedulerTimeType.Stride,
            options _: SchedulerOptions?,
            _ action: @escaping () -> Void
        ) -> any Cancellable {
            let place = unsafe self.timeline.withLockUnchecked { $0.reserve() }

            func scheduleAction(for date: SchedulerTimeType) -> () -> Void {
                return { [weak self] in
                    let nextDate = date.advanced(by: interval)
                    self?.insert(scheduleAction(for: nextDate), at: nextDate, place: place)
                    action()
                }
            }

            self.insert(scheduleAction(for: date), at: date, place: place)

            return AnyCancellable { [weak self] in
                guard let self else { return }
                _ = unsafe self.timeline.withLockUnchecked { $0.remove(place) }
            }
        }

        public func schedule(
            after date: SchedulerTimeType,
            tolerance _: SchedulerTimeType.Stride,
            options _: SchedulerOptions?,
            _ action: @escaping () -> Void
        ) {
            unsafe self.timeline.withLockUnchecked { _ = $0.insert(action, at: date) }
        }

        public func schedule(options _: SchedulerOptions?, _ action: @escaping () -> Void) {
            unsafe self.timeline.withLockUnchecked { _ = $0.insert(action, at: $0.now) }
        }

        /// The earliest date an action waits for.
        private var next: SchedulerTimeType? {
            unsafe self.timeline.withLockUnchecked { $0.next }
        }

        /// Takes the action that is due first by `instant`, moving `now` to its date. With none due, moves `now` to
        /// `instant`. An instant before `now` takes and moves nothing, as Point-Free's scheduler.
        private func next(through instant: SchedulerTimeType) -> (() -> Void)? {
            unsafe self.timeline.withLockUnchecked { timeline in
                guard timeline.now <= instant else { return nil }
                return timeline.advance(to: instant)
            }
        }

        private func insert(
            _ action: @escaping () -> Void,
            at date: SchedulerTimeType,
            place: Timeline.Place
        ) {
            unsafe self.timeline.withLockUnchecked { $0.insert(action, at: date, place: place) }
        }
    }

    extension DispatchQueue {
        /// A test scheduler of dispatch queues.
        public static var test: TestSchedulerOf<DispatchQueue> {
            // NB: `DispatchTime(uptimeNanoseconds: 0) == .now())`. Use `1` for consistency.
            TestScheduler(now: DispatchQueue.SchedulerTimeType(DispatchTime(uptimeNanoseconds: 1)))
        }
    }

    extension UIScheduler {
        /// A test scheduler compatible with type erased UI schedulers.
        public static var test: TestSchedulerOf<Self> {
            // NB: `DispatchTime(uptimeNanoseconds: 0) == .now())`. Use `1` for consistency.
            TestScheduler(now: UIScheduler.SchedulerTimeType(DispatchTime(uptimeNanoseconds: 1)))
        }
    }

    extension OperationQueue {
        /// A test scheduler of operation queues.
        public static var test: TestSchedulerOf<OperationQueue> {
            TestScheduler(now: OperationQueue.SchedulerTimeType(Date(timeIntervalSince1970: 0)))
        }
    }

    extension RunLoop {
        /// A test scheduler of run loops.
        public static var test: TestSchedulerOf<RunLoop> {
            TestScheduler(now: RunLoop.SchedulerTimeType(Date(timeIntervalSince1970: 0)))
        }
    }

    /// A convenience type to specify a `TestScheduler` by the scheduler it wraps rather than by the
    /// time type and options type.
    public typealias TestSchedulerOf<Scheduler> = TestScheduler<
        Scheduler.SchedulerTimeType, Scheduler.SchedulerOptions
    > where Scheduler: _CombineScheduler
#endif
