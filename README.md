# pointfreeco-combine-schedulers

A fork of [pointfreeco/combine-schedulers](https://github.com/pointfreeco/combine-schedulers) 1.2.2: its API over rule.codes' packages. Not affiliated with pointfreeco.

The original is the work of pointfreeco, under the MIT licence, and is available at the link above. Its code in this fork keeps that licence and its notice (`LICENSE-MIT`). rule.codes' own code is under the AGPL 3.0 only, so the package as a whole is under the AGPL 3.0 (`LICENSE`), or under the [commercial licence](https://rule.codes/licence), which is not on sale yet.

The API of Point-Free's [combine-schedulers](https://github.com/pointfreeco/combine-schedulers) 1.2.2, over rule.codes.

Code that is written against Point-Free's library builds against this one when its manifest changes the lines below. The module is still `CombineSchedulers`, and Point-Free's own tests pass against it.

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
// Point-Free's package
.package(url: "https://github.com/pointfreeco/combine-schedulers", from: "1.2.2")
.product(name: "CombineSchedulers", package: "combine-schedulers")

// This fork
.package(url: "https://github.com/rule-forks/pointfreeco-combine-schedulers", branch: "main")
.product(name: "CombineSchedulers", package: "pointfreeco-combine-schedulers")
```

On Apple platforms the manifest also declares at least version 27 for each platform it builds for, because this package does:

```swift
platforms: [.macOS("27.0"), .iOS("27.0")]
```

SwiftPM names a package by the last part of its URL, so the `package:` name changes in every product the manifest takes from it. Where another dependency still takes `https://github.com/pointfreeco/combine-schedulers`, the root package also sets a mirror, and SwiftPM fetches this fork in its place. SwiftPM matches the address as the other dependency writes it, with or without `.git` at the end, so set the line that fits, or both:

```sh
swift package config set-mirror --original https://github.com/pointfreeco/combine-schedulers --mirror https://github.com/rule-forks/pointfreeco-combine-schedulers
swift package config set-mirror --original https://github.com/pointfreeco/combine-schedulers.git --mirror https://github.com/rule-forks/pointfreeco-combine-schedulers
```

A dependency that names a version of the upstream then takes this fork's `main` as well, because the root package names that branch. A scratch package on Linux with Swift 6.4.2 proved these lines on 14 December 2026: with the mirror it builds, and without it SwiftPM refuses two packages with the same modules.

On Apple platforms a mirror helps only where the package that takes the original declares version 27 too: SwiftPM refuses a package that depends on one with a higher minimum version than its own. Most libraries declare a lower one, and such a library needs a fork of its own before it can stand beside this one there. Linux has no such limit.

Name the branch `main`: there are no version tags until rule.codes' packages have theirs. It builds with Swift 6.4 for Linux and for macOS, iOS, tvOS, watchOS and visionOS 27.

Where Apple's Combine is missing (Linux, Android), the trait `OpenCombineSchedulers` gives the same API over [OpenCombine-OpenCombine](https://github.com/rule-forks/OpenCombine-OpenCombine), as in Point-Free's library. It is on by default off Apple's platforms only, also as there.

No rule.codes package depends on this one.

## Notice

The names, documentation and the code marked above as Point-Free's are Point-Free's, under the MIT licence in `LICENSE-MIT`. Each file that comes from the upstream keeps its header.

## License

- rule.codes' own code: the AGPL 3.0 only (`LICENSE`), or the [commercial licence](https://rule.codes/licence), which is not on sale yet.
- The original's code: the MIT licence (`LICENSE-MIT`).
