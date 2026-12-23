#if !(os(iOS) && (arch(i386) || arch(arm)))
    #if canImport(Combine) || OpenCombineSchedulers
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
                public typealias Output = Scheduler.SchedulerTimeType
                public typealias Failure = Never

                public let interval: Scheduler.SchedulerTimeType.Stride
                public let options: Scheduler.SchedulerOptions?
                public let scheduler: Scheduler
                public let tolerance: Scheduler.SchedulerTimeType.Stride?

                private lazy var routingSubscription: RoutingSubscription = {
                    return RoutingSubscription(parent: self)
                }()

                internal var isConnected: Bool {
                    return routingSubscription.isConnected
                }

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

                private class RoutingSubscription: Subscription, Subscriber, CustomStringConvertible,
                    CustomReflectable, CustomPlaygroundDisplayConvertible
                {
                    typealias Input = Scheduler.SchedulerTimeType
                    typealias Failure = Never

                    private typealias ErasedSubscriber = AnySubscriber<Output, Failure>

                    // SAFETY: a value of this type is reached only inside `routing`'s lock.
                    private struct Routing: @unchecked Sendable {
                        var subscribers: [ErasedSubscriber] = []
                        var isConnected = false
                    }

                    // SAFETY: subscribers attach, connect and cancel synchronously from any thread.
                    private let routing = Mutex(Routing())

                    private var inner: Inner<RoutingSubscription>?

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

                    init(parent: Publishers.Timer<Scheduler>) {
                        self.inner = Inner(parent, self)
                    }

                    func addSubscriber<Sub: Subscriber>(_ sub: Sub)
                    where
                        Sub.Failure == Failure,
                        Sub.Input == Output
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

                public func receive<Sub: Subscriber>(subscriber: Sub)
                where Failure == Sub.Failure, Output == Sub.Input {
                    routingSubscription.addSubscriber(subscriber)
                }

                public func connect() -> any Cancellable {
                    routingSubscription.isConnected = true
                    return routingSubscription
                }

                private typealias Parent = Publishers.Timer
                private final class Inner<Downstream: Subscriber>: NSObject, Subscription,
                    CustomReflectable,
                    CustomPlaygroundDisplayConvertible
                where
                    Downstream.Input == Scheduler.SchedulerTimeType,
                    Downstream.Failure == Never
                {
                    // SAFETY: a value of this type is reached only inside `timing`'s lock.
                    private struct Timing: @unchecked Sendable {
                        var cancellable: (any Cancellable)?
                        var downstream: Downstream?
                        var parent: Parent<Scheduler>?
                        var started = false
                        var demand: Subscribers.Demand = .max(0)
                    }

                    // SAFETY: the scheduler fires on its own thread while the subscriber asks and cancels on others.
                    private let timing: Mutex<Timing>

                    override var description: String { return "Timer" }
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
                    var playgroundDescription: Any { return description }

                    init(_ parent: Parent<Scheduler>, _ downstream: Downstream) {
                        self.timing = Mutex(Timing(downstream: downstream, parent: parent))
                        super.init()
                    }

                    func enqueue() {
                        let parent = timing.withLock { timing -> UncheckedSendable<Parent<Scheduler>?> in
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
                        let fired = timing.withLock { timing -> UncheckedSendable<(Downstream, Parent<Scheduler>)?> in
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
            }
        }
    #endif

#endif
