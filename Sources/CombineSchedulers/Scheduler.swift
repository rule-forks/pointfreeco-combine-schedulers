#if canImport(Combine) || OpenCombineSchedulers
    #if canImport(Combine)
        @unsafe @preconcurrency public import Combine
    #else
        public import OpenCombineShim
    #endif
    import ConcurrencyExtras

    extension Scheduler {
        @concurrent
        public func sleep(
            for duration: SchedulerTimeType.Stride,
            tolerance: SchedulerTimeType.Stride = .zero,
            options: SchedulerOptions? = nil
        ) async throws {
            try Task.checkCancellation()
            _ =
                await self
                .timer(interval: duration, tolerance: tolerance, options: options)
                .first { _ in true }
            try Task.checkCancellation()
        }

        @concurrent
        public func sleep(
            until deadline: SchedulerTimeType,
            tolerance: SchedulerTimeType.Stride = .zero,
            options: SchedulerOptions? = nil
        ) async throws {
            try await self.sleep(
                for: self.now.distance(to: deadline),
                tolerance: tolerance,
                options: options
            )
        }

        public func timer(
            interval: SchedulerTimeType.Stride,
            tolerance: SchedulerTimeType.Stride = .zero,
            options: SchedulerOptions? = nil
        ) -> AsyncStream<SchedulerTimeType> {
            @UncheckedSendable var scheduler = self
            return AsyncStream { [$scheduler] continuation in
                let cancellable = UncheckedSendable(
                    self.schedule(
                        after: self.now.advanced(by: interval),
                        interval: interval,
                        tolerance: tolerance,
                        options: options
                    ) {
                        continuation.yield($scheduler.wrappedValue.now)
                    }
                )
                continuation.onTermination = { _ in
                    cancellable.wrappedValue.cancel()
                }
            }
        }

        public func measure(_ work: () throws -> Void) rethrows -> SchedulerTimeType.Stride {
            let start = self.now
            try work()
            return start.distance(to: self.now)
        }
    }
#endif
