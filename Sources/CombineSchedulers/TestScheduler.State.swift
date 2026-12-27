#if canImport(Combine) || OpenCombineSchedulers && (os(Linux) || os(Android))
    public import Clock_Concurrency

    extension TestScheduler {
        // SAFETY: a value of this type is reached only inside `state`'s lock.
        @usableFromInline struct State: @unchecked Sendable {
            @usableFromInline var now: SchedulerTimeType
            @usableFromInline var sorted: Clock.Test.Timeline<SchedulerTimeType, Scheduled>
            @usableFromInline var appended: [(place: Clock.Test.Timeline<SchedulerTimeType, Scheduled>.Place, scheduled: Scheduled)] = []

            @usableFromInline init(now: SchedulerTimeType, sorted: Clock.Test.Timeline<SchedulerTimeType, Scheduled>) {
                self.now = now
                self.sorted = sorted
            }
        }
    }

    extension TestScheduler.State {
        @inlinable var first: SchedulerTimeType? {
            self.sorted.next ?? self.appended.first?.scheduled.date
        }

        @inlinable mutating func take(through instant: SchedulerTimeType) -> TestScheduler<SchedulerTimeType, SchedulerOptions>.Scheduled? {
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
