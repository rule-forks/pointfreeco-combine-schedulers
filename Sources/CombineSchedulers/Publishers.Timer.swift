#if !(os(iOS) && (arch(i386) || arch(arm)))
    #if canImport(Combine) || OpenCombineSchedulers
        #if canImport(Combine)
            public import Combine
        #else
            public import OpenCombineShim
        #endif
        import Foundation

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

                    private let lock = NSLock()

                    private var inner: Inner<RoutingSubscription>?
                    private var subscribers: [ErasedSubscriber] = []

                    private var _lockedIsConnected = false
                    var isConnected: Bool {
                        get {
                            lock.lock()
                            defer { lock.unlock() }
                            return _lockedIsConnected
                        }

                        set {
                            lock.lock()
                            let oldValue = _lockedIsConnected
                            _lockedIsConnected = newValue

                            let inner = self.inner
                            lock.unlock()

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
                        lock.lock()
                        subscribers.append(AnySubscriber(sub))
                        lock.unlock()

                        sub.receive(subscription: self)
                    }

                    func receive(subscription: any Subscription) {
                        lock.lock()
                        let subscribers = self.subscribers
                        lock.unlock()

                        for sub in subscribers {
                            sub.receive(subscription: subscription)
                        }
                    }

                    func receive(_ value: Input) -> Subscribers.Demand {
                        var resultingDemand: Subscribers.Demand = .max(0)
                        lock.lock()
                        let subscribers = self.subscribers
                        let isConnected = _lockedIsConnected
                        lock.unlock()

                        guard isConnected else { return .none }

                        for sub in subscribers {
                            resultingDemand += sub.receive(value)
                        }
                        return resultingDemand
                    }

                    func receive(completion: Subscribers.Completion<Failure>) {
                        lock.lock()
                        let subscribers = self.subscribers
                        lock.unlock()

                        for sub in subscribers {
                            sub.receive(completion: completion)
                        }
                    }

                    func request(_ demand: Subscribers.Demand) {
                        lock.lock()
                        let inner = self.inner
                        lock.unlock()

                        inner?.request(demand)
                    }

                    func cancel() {
                        lock.lock()
                        let inner = self.inner
                        _lockedIsConnected = false
                        self.subscribers = []
                        lock.unlock()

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
                    private var cancellable: (any Cancellable)?
                    private let lock = NSLock()
                    private var downstream: Downstream?
                    private var parent: Parent<Scheduler>?
                    private var started: Bool
                    private var demand: Subscribers.Demand

                    override var description: String { return "Timer" }
                    var customMirror: Mirror {
                        lock.lock()
                        defer { lock.unlock() }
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
                        self.parent = parent
                        self.downstream = downstream
                        self.started = false
                        self.demand = .max(0)
                        super.init()
                    }

                    func enqueue() {
                        lock.lock()
                        guard let parent = self.parent, !started else {
                            lock.unlock()
                            return
                        }

                        started = true
                        lock.unlock()

                        self.cancellable = parent.scheduler.schedule(
                            after: parent.scheduler.now.advanced(by: parent.interval),
                            interval: parent.interval,
                            tolerance: parent.tolerance ?? .zero,
                            options: parent.options
                        ) {
                            self.timerFired()
                        }
                    }

                    func cancel() {
                        lock.lock()
                        guard let t = self.cancellable else {
                            lock.unlock()
                            return
                        }

                        downstream = nil
                        parent = nil
                        started = false
                        demand = .max(0)
                        lock.unlock()

                        t.cancel()
                    }

                    func request(_ n: Subscribers.Demand) {
                        lock.lock()
                        defer { lock.unlock() }
                        guard parent != nil else {
                            return
                        }
                        demand += n
                    }

                    func timerFired() {
                        lock.lock()
                        guard let ds = downstream, let parent = self.parent else {
                            lock.unlock()
                            return
                        }

                        guard demand > 0 else {
                            lock.unlock()
                            return
                        }

                        demand -= 1
                        lock.unlock()

                        let extra = ds.receive(parent.scheduler.now)
                        guard extra > 0 else {
                            return
                        }

                        lock.lock()
                        demand += extra
                        lock.unlock()
                    }
                }
            }
        }
    #endif

#endif
