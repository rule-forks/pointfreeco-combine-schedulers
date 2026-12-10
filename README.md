# pointfreeco-combine-schedulers

The API of Point-Free's [combine-schedulers](https://github.com/pointfreeco/combine-schedulers) 1.2.2, over rule.codes. This package and the rule.codes packages it links are under AGPL 3.0 only (`LICENSE.md`); a commercial licence is sold at https://rule.codes.

Code that is written against Point-Free's library builds against this one by changing the package it names. The module is still `CombineSchedulers`, and Point-Free's own tests pass against it.

rule.codes has no package for Combine's schedulers: every type here adapts Combine's `Scheduler`. Where a type keeps time, the time comes from rule.codes' [clock](https://github.com/rule-codes/clock).

| Point-Free's name | What gives it here |
|---|---|
| `TestScheduler`, `TestSchedulerOf`, `.test` | a wrapper around `Clock.Test.Timeline` of rule.codes' clock, the value that also holds the sleepers of `Clock.Test`: the timeline keeps `now` and the scheduled actions and gives the order they run in; the wrapper runs them, behind rule.codes' [lock](https://github.com/rule-codes/lock) |
| `ImmediateScheduler`, `ImmediateSchedulerOf`, `.immediate` | Point-Free's code: it runs each action at once and its `now` never moves, so it keeps no time. `Clock.Immediate` moves `now` and sleeps asynchronously, which Combine's scheduler does not |
| `UnimplementedScheduler`, `UnimplementedSchedulerOf`, `.unimplemented`, and the deprecated `FailingScheduler`, `.failing` | Point-Free's code: it reports an issue through IssueReporting and goes on, where `Clock.Unimplemented` stops the program |
| `AnyScheduler`, `AnySchedulerOf`, `eraseToAnyScheduler()` | Point-Free's code: an erasure of Combine's protocol |
| `UIScheduler` | Point-Free's code: a scheduler on Dispatch's main queue |
| `Publishers.Timer`, `timerPublisher(every:)` | Point-Free's code, after Foundation's timer publisher, with Foundation's `NSLock` |
| `Scheduler.sleep(for:)`, `sleep(until:)`, `timer(interval:)`, `measure(_:)` | Point-Free's code: extensions of Combine's protocol |
| `Scheduler.animation(_:)`, `transaction(_:)`, `animate(withDuration:)` | Point-Free's code: SwiftUI and UIKit helpers |

```swift
.package(url: "https://github.com/rule-forks/pointfreeco-combine-schedulers", branch: "main")

.product(name: "CombineSchedulers", package: "pointfreeco-combine-schedulers")
```

Name the branch `main`: there are no version tags until rule.codes' packages have theirs. It builds with Swift 6.4 for macOS, iOS, tvOS, watchOS and visionOS 27. On Linux the module is empty: there is no Combine, and Point-Free's OpenCombine path is not kept.

Two differences from Point-Free's `TestScheduler`, both for an action scheduled for a date before `now`: `now` stays where it is while that action runs, and `run()` runs it and returns.

No rule.codes package depends on this one.

## License

The names, documentation and the code marked above as Point-Free's are Point-Free's, under the MIT licence in `LICENSE`. This package's own code is under AGPL 3.0 only, in `LICENSE.md`.
