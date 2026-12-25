// Where neither Combine nor OpenCombine is linked, as on Windows, CombineSchedulers is empty, as
// Point-Free's is there. The skip states why no test runs; without it a test run proves nothing.
#if !canImport(Combine) && !os(Linux) && !os(Android)
  import XCTest

  final class UnavailableTests: XCTestCase {
    func testCombineSchedulersIsEmpty() throws {
      throw XCTSkip("CombineSchedulers is empty here: neither Combine nor OpenCombine is linked")
    }
  }
#endif
