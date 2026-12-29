import XCTest

@testable import ci

final class AttemptTests: XCTestCase {
    let success = Check(result: "success", outputs: ["outcome": "success"])
    let infrastructure = Check(result: "success", outputs: ["outcome": "infrastructure"])
    let abandoned = Check(result: "abandoned", outputs: nil)
    let skipped = Check(result: "skipped", outputs: nil)

    func testFirstAttemptPasses() {
        XCTAssertNoThrow(try verifyAttempts(["first": success, "second": skipped, "third": skipped]))
    }

    func testRunnerNeverArrived() {
        XCTAssertNoThrow(try verifyAttempts(["first": abandoned, "second": success, "third": skipped]))
    }

    func testRunnerAndSimulatorFailuresCanRecover() {
        XCTAssertNoThrow(try verifyAttempts(["first": infrastructure, "second": abandoned, "third": success]))
    }

    func testCheckoutFailureSkipsTheCheck() {
        let checkout = Check(result: "success", outputs: ["outcome": "skipped"])

        XCTAssertNoThrow(try verifyAttempts(["first": checkout, "second": success, "third": skipped]))
    }

    func testExhaustionAndMissingAttemptsFail() {
        XCTAssertThrowsError(try verifyAttempts(["first": abandoned, "second": infrastructure, "third": abandoned]))
        XCTAssertThrowsError(try verifyAttempts(["first": abandoned, "second": skipped, "third": skipped]))
        XCTAssertThrowsError(try verifyAttempts(["first": infrastructure, "third": success]))
        XCTAssertThrowsError(try verifyAttempts([:]))
    }

    func testStepFailuresCannotBeHiddenByJobStatusOrALaterSuccess() {
        for outcome in ["failure", "build", "test", "cancelled", "unknown"] {
            let check = Check(result: "success", outputs: ["outcome": outcome])

            XCTAssertThrowsError(try verifyAttempts(["first": check, "second": success]))
            XCTAssertThrowsError(try verifyAttempts(["first": abandoned, "second": check, "third": success]))
        }
    }

    func testJobFailureAfterStepSuccessFails() {
        let failed = Check(result: "failure", outputs: ["outcome": "success"])

        XCTAssertThrowsError(try verifyAttempts(["first": failed]))
    }

    func testLintGateRequiresFormattingForCodeChangesOnly() {
        let code = Check(result: "success", outputs: ["code": "true"])
        let docs = Check(result: "success", outputs: ["code": "false"])

        XCTAssertNoThrow(try gate("lint", ["scope": code, "format": success]))
        XCTAssertNoThrow(try gate("lint", ["scope": docs, "format": skipped]))
        XCTAssertNoThrow(try gate("lint", ["scope": code, "format": skipped], draft: true))
        XCTAssertThrowsError(try gate("lint", ["scope": code, "format": abandoned]))
        XCTAssertThrowsError(try gate("lint", ["scope": code, "format": skipped]))
        XCTAssertThrowsError(try gate("lint", ["scope": success, "format": skipped]))
        XCTAssertThrowsError(try gate("api-gate", ["scope": code, "lint": success, "model-versions": success]))
        XCTAssertThrowsError(try gate("lint", ["scope": abandoned], draft: true))
    }
}
