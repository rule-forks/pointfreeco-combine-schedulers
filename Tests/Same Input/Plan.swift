import CombineSchedulers
import Dispatch

#if canImport(Combine)
    import Combine
#else
    import OpenCombineShim
#endif

/// Plans for a `TestScheduler`: actions at random dates, equal and past ones too, repeating ones, actions that
/// schedule, cancel or advance, and rows of `advance` and `run`. Every date is a whole millisecond from the start.
struct Plan {
    enum Kind {
        case soon
        case after(Int, fromNow: Bool)
        case repeating(Int, fromNow: Bool, every: Int, runs: Int)
    }

    enum Effect {
        case schedule(Int)
        case cancel(Int)
        case advance
    }

    struct Action {
        let kind: Kind
        let effects: [Effect]
        let erased: Bool
        let dropped: Bool
    }

    enum Step {
        case schedule(Int)
        case cancel(Int)
        case forward(Int)
        case until(Int)
        case run
    }

    let actions: [Action]
    let steps: [Step]

    init(_ random: inout Random) {
        let count = random.number(1...6)
        actions = (0..<count).map { index in
            // An action schedules only later ones, so every plan ends.
            var effects: [Effect] = []
            while effects.count < 3, random.chance(35) {
                switch random.number(0...4) {
                case 0, 1: if index + 1 < count { effects.append(.schedule(random.number((index + 1)...(count - 1)))) }
                case 2, 3: effects.append(.cancel(random.number(0...(count - 1))))
                default: effects.append(.advance)
                }
            }
            let fromNow = random.chance(50)
            let date = fromNow ? random.number(-3...8) : random.number(-2...12)
            let kind: Kind =
                switch random.number(0...5) {
                case 0: .soon
                case 1, 2, 3: .after(date, fromNow: fromNow)
                default: .repeating(date, fromNow: fromNow, every: random.number(0...4), runs: random.number(1...4))
                }
            return Action(kind: kind, effects: effects, erased: random.chance(20), dropped: random.chance(8))
        }
        var steps: [Step] = (0..<random.number(1...count)).map { _ in .schedule(random.number(0...(count - 1))) }
        for _ in 0..<random.number(1...10) {
            let step: Step =
                switch random.number(0...9) {
                case 0, 1: .schedule(random.number(0...(count - 1)))
                case 2: .cancel(random.number(0...(count - 1)))
                case 3, 4, 5: .forward(random.number(-2...6))
                case 6: .forward(0)
                case 7, 8: .until(random.number(-2...20))
                default: .run
                }
            steps.append(step)
        }
        self.steps = steps
    }

    var text: String {
        let actions = actions.enumerated().map { "a\($0) \($1.kind) \($1.effects)\($1.erased ? " erased" : "")\($1.dropped ? " dropped" : "")" }
        return "\(actions.joined(separator: "; ")) | \(steps.map { "\($0)" }.joined(separator: ", "))"
    }

    /// Which action runs and in which order, `now` at each action and after each step.
    func played() -> String {
        let world = World(self)
        for step in steps {
            switch step {
            case .schedule(let index): world.schedule(index)
            case .cancel(let index): world.cancel(index)
            case .forward(0): world.scheduler.advance()
            case .forward(let amount): world.scheduler.advance(by: .milliseconds(amount))
            case .until(let date): world.scheduler.advance(to: World.time(date))
            case .run:
                // With an action dated before `now`, the original's `run` can go on for ever: run what is due first.
                world.scheduler.advance()
                world.scheduler.run()
            }
            world.log.append("after \(step): now \(world.now)")
        }
        return world.log.joined(separator: "\n")
    }
}

private final class World {
    static let start = 1_000_000_000

    let plan: Plan
    let scheduler = TestScheduler<DispatchQueue.SchedulerTimeType, DispatchQueue.SchedulerOptions>(now: World.time(0))
    var log: [String] = []
    private var tokens: [Int: [any Cancellable]] = [:]

    init(_ plan: Plan) { self.plan = plan }

    static func time(_ milliseconds: Int) -> DispatchQueue.SchedulerTimeType {
        DispatchQueue.SchedulerTimeType(DispatchTime(uptimeNanoseconds: UInt64(start + milliseconds * 1_000_000)))
    }

    var now: Int { (Int(scheduler.now.dispatchTime.uptimeNanoseconds) - World.start) / 1_000_000 }

    func cancel(_ index: Int) {
        for token in tokens[index] ?? [] { token.cancel() }
    }

    func schedule(_ index: Int) {
        let action = plan.actions[index]
        let erased = scheduler.eraseToAnyScheduler()
        switch action.kind {
        case .soon:
            let run = { self.run(index, "soon") }
            action.erased ? erased.schedule(run) : scheduler.schedule(run)

        case .after(let date, let fromNow):
            let at = World.time(fromNow ? now + date : date)
            let run = { self.run(index, "after") }
            action.erased ? erased.schedule(after: at, run) : scheduler.schedule(after: at, run)

        case .repeating(let date, let fromNow, let interval, let runs):
            let at = World.time(fromNow ? now + date : date)
            var count = 0
            var own: (any Cancellable)?
            let run = {
                count += 1
                if count >= runs { own?.cancel() }
                self.run(index, "repeat \(count)")
            }
            let token =
                action.erased
                ? erased.schedule(after: at, interval: .milliseconds(interval), run)
                : scheduler.schedule(after: at, interval: .milliseconds(interval), run)
            // A timer whose handle nothing keeps is cancelled as it is dropped.
            if !action.dropped {
                own = token
                tokens[index, default: []].append(token)
            }
        }
    }

    private func run(_ index: Int, _ kind: String) {
        log.append("a\(index) \(kind) at \(now)")
        guard log.count < 2_000 else { return }
        for effect in plan.actions[index].effects {
            switch effect {
            case .schedule(let other): schedule(other)
            case .cancel(let other): cancel(other)
            case .advance: scheduler.advance()
            }
        }
    }
}
