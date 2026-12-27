#if canImport(Combine) || OpenCombineSchedulers && (os(Linux) || os(Android))
    extension TestScheduler {
        // SAFETY: the action runs on the thread that advances the scheduler, as upstream's does; nothing else calls it.
        @usableFromInline struct Scheduled: @unchecked Sendable {
            @usableFromInline let date: SchedulerTimeType
            @usableFromInline let action: () -> Void

            @usableFromInline init(date: SchedulerTimeType, action: @escaping () -> Void) {
                self.date = date
                self.action = action
            }
        }
    }
#endif
