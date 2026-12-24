#if !(os(iOS) && (arch(i386) || arch(arm)))
    #if canImport(Combine) || OpenCombineSchedulers && (os(Linux) || os(Android))
        #if canImport(Combine)
            public import Combine
        #else
            public import OpenCombineShim
        #endif
        import ConcurrencyExtras
        import Foundation
        import Synchronization

        @available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
        extension Scheduler {
            public func timerPublisher(
                every interval: SchedulerTimeType.Stride,
                tolerance: SchedulerTimeType.Stride? = nil,
                options: SchedulerOptions? = nil
            ) -> Publishers.Timer<Self> {
                Publishers.Timer(every: interval, tolerance: tolerance, scheduler: self, options: options)
            }
        }

        @available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
        extension Publishers {
            public final class Timer<Scheduler: _CombineScheduler>: ConnectablePublisher {
                public let interval: Scheduler.SchedulerTimeType.Stride
                public let options: Scheduler.SchedulerOptions?
                public let scheduler: Scheduler
                public let tolerance: Scheduler.SchedulerTimeType.Stride?

                private lazy var routingSubscription: RoutingSubscription = {
                    return RoutingSubscription(parent: self)
                }()

                public init(
                    every interval: Scheduler.SchedulerTimeType.Stride,
                    tolerance: Scheduler.SchedulerTimeType.Stride? = nil,
                    scheduler: Scheduler,
                    options: Scheduler.SchedulerOptions? = nil
                ) {
                    self.interval = interval
                    self.options = options
                    self.scheduler = scheduler
                    self.tolerance = tolerance
                }
            }
        }

        @available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
        extension Publishers.Timer {
            public typealias Output = Scheduler.SchedulerTimeType

            public typealias Failure = Never

            internal var isConnected: Bool {
                return routingSubscription.isConnected
            }

            public func receive<Sub: Subscriber>(subscriber: Sub)
            where Failure == Sub.Failure, Output == Sub.Input {
                routingSubscription.addSubscriber(subscriber)
            }

            public func connect() -> any Cancellable {
                routingSubscription.isConnected = true
                return routingSubscription
            }

            fileprivate typealias Parent = Publishers.Timer
        }

        @available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
        extension Publishers.Timer {
            fileprivate class RoutingSubscription: Subscription, Subscriber, CustomStringConvertible,
                CustomReflectable, CustomPlaygroundDisplayConvertible
            {
                // SAFETY: subscribers attach, connect and cancel synchronously from any thread.
                private let routing = Mutex(Routing())

                private var inner: Inner<RoutingSubscription>?

                init(parent: Publishers.Timer<Scheduler>) {
                    self.inner = Inner(parent, self)
                }
            }
        }

        @available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
        extension Publishers.Timer.RoutingSubscription {
            typealias Input = Scheduler.SchedulerTimeType

            typealias Failure = Never

            private typealias ErasedSubscriber = AnySubscriber<Publishers.Timer<Scheduler>.Output, Failure>

            var isConnected: Bool {
                get {
                    routing.withLock { $0.isConnected }
                }

                set {
                    let oldValue = routing.withLock { routing in
                        defer { routing.isConnected = newValue }
                        return routing.isConnected
                    }

                    guard newValue, !oldValue else {
                        return
                    }
                    inner?.enqueue()
                }
            }

            var description: String { return "Timer" }

            var customMirror: Mirror { return inner?.customMirror ?? Mirror(self, children: [:]) }

            var playgroundDescription: Any { return description }

            var combineIdentifier: CombineIdentifier { return inner?.combineIdentifier ?? CombineIdentifier() }

            func addSubscriber<Sub: Subscriber>(_ sub: Sub)
            where
                Sub.Failure == Failure,
                Sub.Input == Publishers.Timer<Scheduler>.Output
            {
                let erased = UncheckedSendable(AnySubscriber(sub))
                routing.withLock { $0.subscribers.append(erased.value) }

                sub.receive(subscription: self)
            }

            func receive(subscription: any Subscription) {
                let subscribers = routing.withLock { UncheckedSendable($0.subscribers) }.value

                for sub in subscribers {
                    sub.receive(subscription: subscription)
                }
            }

            func receive(_ value: Input) -> Subscribers.Demand {
                var resultingDemand: Subscribers.Demand = .max(0)
                let (subscribers, isConnected) = routing.withLock {
                    UncheckedSendable(($0.subscribers, $0.isConnected))
                }.value

                guard isConnected else { return .none }

                for sub in subscribers {
                    resultingDemand += sub.receive(value)
                }
                return resultingDemand
            }

            func receive(completion: Subscribers.Completion<Failure>) {
                let subscribers = routing.withLock { UncheckedSendable($0.subscribers) }.value

                for sub in subscribers {
                    sub.receive(completion: completion)
                }
            }

            func request(_ demand: Subscribers.Demand) {
                inner?.request(demand)
            }

            func cancel() {
                _ = routing.withLock { routing -> UncheckedSendable<[ErasedSubscriber]> in
                    let subscribers = routing.subscribers
                    routing.isConnected = false
                    routing.subscribers = []
                    return UncheckedSendable(subscribers)
                }

                inner?.cancel()
            }
        }

        @available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
        extension Publishers.Timer.RoutingSubscription {
            // SAFETY: a value of this type is reached only inside `routing`'s lock.
            private struct Routing: @unchecked Sendable {
                var subscribers: [ErasedSubscriber] = []
                var isConnected = false
            }
        }

        @available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
        extension Publishers.Timer {
            fileprivate final class Inner<Downstream: Subscriber>: Subscription,
                CustomStringConvertible,
                CustomReflectable,
                CustomPlaygroundDisplayConvertible
            where
                Downstream.Input == Scheduler.SchedulerTimeType,
                Downstream.Failure == Never
            {
                // SAFETY: the scheduler fires on its own thread while the subscriber asks and cancels on others.
                private let timing: Mutex<Timing>

                init(_ parent: Parent<Scheduler>, _ downstream: Downstream) {
                    self.timing = Mutex(Timing(downstream: downstream, parent: parent))
                }
            }
        }

        @available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
        extension Publishers.Timer.Inner {
            var customMirror: Mirror {
                let (downstream, parent) = timing.withLock {
                    UncheckedSendable(($0.downstream, $0.parent))
                }.value
                return Mirror(
                    self,
                    children: [
                        "downstream": downstream as Any,
                        "interval": parent?.interval as Any,
                        "tolerance": parent?.tolerance as Any,
                    ]
                )
            }

            var description: String { return "Timer" }

            var playgroundDescription: Any { return description }

            func enqueue() {
                let parent = timing.withLock { timing -> UncheckedSendable<Publishers.Timer<Scheduler>.Parent<Scheduler>?> in
                    guard let parent = timing.parent, !timing.started else {
                        return UncheckedSendable(nil)
                    }
                    timing.started = true
                    return UncheckedSendable(parent)
                }.value
                guard let parent else {
                    return
                }

                let cancellable = parent.scheduler.schedule(
                    after: parent.scheduler.now.advanced(by: parent.interval),
                    interval: parent.interval,
                    tolerance: parent.tolerance ?? .zero,
                    options: parent.options
                ) {
                    self.timerFired()
                }
                let scheduled = UncheckedSendable(cancellable)
                timing.withLock { $0.cancellable = scheduled.value }
            }

            func cancel() {
                let released = timing.withLock { timing -> UncheckedSendable<Timing?> in
                    guard timing.cancellable != nil else {
                        return UncheckedSendable(nil)
                    }
                    let released = timing
                    timing.downstream = nil
                    timing.parent = nil
                    timing.started = false
                    timing.demand = .max(0)
                    return UncheckedSendable(released)
                }.value

                released?.cancellable?.cancel()
            }

            func request(_ n: Subscribers.Demand) {
                timing.withLock { timing in
                    guard timing.parent != nil else {
                        return
                    }
                    timing.demand += n
                }
            }

            func timerFired() {
                let fired = timing.withLock { timing -> UncheckedSendable<(Downstream, Publishers.Timer<Scheduler>.Parent<Scheduler>)?> in
                    guard let downstream = timing.downstream, let parent = timing.parent, timing.demand > 0 else {
                        return UncheckedSendable(nil)
                    }
                    timing.demand -= 1
                    return UncheckedSendable((downstream, parent))
                }.value
                guard let (ds, parent) = fired else {
                    return
                }

                let extra = ds.receive(parent.scheduler.now)
                guard extra > 0 else {
                    return
                }

                timing.withLock { $0.demand += extra }
            }
        }

        @available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
        extension Publishers.Timer.Inner {
            // SAFETY: a value of this type is reached only inside `timing`'s lock.
            private struct Timing: @unchecked Sendable {
                var cancellable: (any Cancellable)?
                var downstream: Downstream?
                var parent: Publishers.Timer<Scheduler>.Parent<Scheduler>?
                var started = false
                var demand: Subscribers.Demand = .max(0)
            }
        }
    #endif

#endif
