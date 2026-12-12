# pointfreeco-combine-schedulers

The API of Point-Free's [combine-schedulers](https://github.com/pointfreeco/combine-schedulers) 1.2.2, over rule.codes. This package and the rule.codes packages it links are under AGPL 3.0 only (`LICENSE.md`); a commercial licence is sold at https://rule.codes.

Code that is written against Point-Free's library builds against this one by changing the package it names. The module is still `CombineSchedulers`, and Point-Free's own tests pass against it.

rule.codes has no package for Combine's schedulers: every type here adapts Combine's `Scheduler`. Where a type keeps time, the time comes from rule.codes' [clock](https://github.com/rule-codes/clock).

| Point-Free's name | What gives it here |
|---|---|
| `TestScheduler`, `TestSchedulerOf`, `.test` | a wrapper around `Clock.Test.Timeline` of rule.codes' clock, the value that also holds the sleepers of `Clock.Test`: the timeline gives the order in which the scheduled actions run. The wrapper holds `now` itself, since Point-Free's `now` moves back to the date of an action scheduled before it and a timeline's never moves back |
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

Name the branch `main`: there are no version tags until rule.codes' packages have theirs. It builds with Swift 6.4 for Linux and for macOS, iOS, tvOS, watchOS and visionOS 27.

Where Apple's Combine is missing (Linux, Android), the trait `OpenCombineSchedulers` gives the same API over [OpenCombine-OpenCombine](https://github.com/rule-forks/OpenCombine-OpenCombine), as in Point-Free's library. Coen accepted two differences (rule.codes decision queue, question 69: "Yes, both, the first until the bug closes"):

- The package links OpenCombine on Linux and Android, where Point-Free links it when the trait is on. The trait gates only the sources. A trait condition on a product dependency waits for the toolchain bug [rule-codes/toolchain-issues#1](https://github.com/rule-codes/toolchain-issues/issues/1); this difference goes when it closes.
- The trait is on by default on every platform, where Point-Free enables it only off Apple's platforms. A declarative manifest cannot make a default trait depend on the platform. On Apple's platforms it changes nothing, because the sources take Combine first.

No rule.codes package depends on this one.

## License

The names, documentation and the code marked above as Point-Free's are Point-Free's, under the MIT licence in `LICENSE`. This package's own code is under AGPL 3.0 only, in `LICENSE.md`.
