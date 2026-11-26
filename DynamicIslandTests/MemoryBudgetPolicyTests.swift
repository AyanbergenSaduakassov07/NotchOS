import XCTest
@testable import Atoll

final class MemoryBudgetPolicyTests: XCTestCase {
    private let mb: UInt64 = 1_024 * 1_024
    private func policy() -> MemoryBudgetPolicy {
        MemoryBudgetPolicy(softBudgetBytes: 400 * mb, hardLimitBytes: 1_024 * mb)
    }

    func test_below_budget_does_nothing() {
        var p = policy()
        XCTAssertEqual(p.evaluate(footprint: 200 * mb), .none)
    }

    func test_purges_once_per_crossing_until_rearmed() {
        var p = policy()
        XCTAssertEqual(p.evaluate(footprint: 450 * mb), .purge)
        XCTAssertEqual(p.evaluate(footprint: 450 * mb), .none)
        XCTAssertEqual(p.evaluate(footprint: 380 * mb), .none, "inside hysteresis band: stays disarmed")
        XCTAssertEqual(p.evaluate(footprint: 450 * mb), .none)
        XCTAssertEqual(p.evaluate(footprint: 300 * mb), .none, "below 85% re-arms")
        XCTAssertEqual(p.evaluate(footprint: 450 * mb), .purge)
    }

    func test_over_hard_limit_purges_first_then_offers_restart() {
        var p = policy()
        XCTAssertEqual(p.evaluate(footprint: 1_100 * mb), .purge)
        XCTAssertEqual(p.evaluate(footprint: 1_100 * mb), .offerRestart)
    }

    func test_purge_that_works_avoids_restart() {
        var p = policy()
        XCTAssertEqual(p.evaluate(footprint: 1_100 * mb), .purge)
        XCTAssertEqual(p.evaluate(footprint: 500 * mb), .none)
    }
}
