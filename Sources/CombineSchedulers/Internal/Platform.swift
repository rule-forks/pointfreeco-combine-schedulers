#if canImport(Combine) || OpenCombineSchedulers
    #if canImport(Combine)
        public import Combine
    #else
        public import OpenCombineShim
    #endif

    public typealias _CombineScheduler = Scheduler
#endif
