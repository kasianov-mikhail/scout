import XCTest

@testable import ci

final class AttemptTests: XCTestCase {
    let success = Check(result: .success, outputs: ["outcome": "success"])
    let infrastructure = Check(result: .success, outputs: ["outcome": "infrastructure"])
    let abandoned = Check(result: .abandoned, outputs: nil)
    let skipped = Check(result: .skipped, outputs: nil)

    func testUnknownJobResultCannotProveSuccess() throws {
        let checks: [String: Check] = try decode(#"{"first":{"result":"unexpected","outputs":{"outcome":"success"}}}"#)

        XCTAssertThrowsError(try Attempt.verify(checks))
        let first = try XCTUnwrap(checks["first"])
        XCTAssertThrowsError(try Gate.lint.verify(["scope": first], draft: true))
    }

    func testFirstAttemptPasses() {
        XCTAssertNoThrow(try Attempt.verify(["first": success, "second": skipped, "third": skipped]))
    }

    func testRunnerNeverArrived() {
        XCTAssertNoThrow(try Attempt.verify(["first": abandoned, "second": success, "third": skipped]))
    }

    func testRunnerAndSimulatorFailuresCanRecover() {
        XCTAssertNoThrow(try Attempt.verify(["first": infrastructure, "second": abandoned, "third": success]))
    }

    func testCheckoutFailureSkipsTheCheck() {
        let checkout = Check(result: .success, outputs: ["outcome": "skipped"])

        XCTAssertNoThrow(try Attempt.verify(["first": checkout, "second": success, "third": skipped]))
    }

    func testExhaustionAndMissingAttemptsFail() {
        XCTAssertThrowsError(try Attempt.verify(["first": abandoned, "second": infrastructure, "third": abandoned]))
        XCTAssertThrowsError(try Attempt.verify(["first": abandoned, "second": skipped, "third": skipped]))
        XCTAssertThrowsError(try Attempt.verify(["first": infrastructure, "third": success]))
        XCTAssertThrowsError(try Attempt.verify([:]))
    }

    func testStepFailuresCannotBeHiddenByJobStatusOrALaterSuccess() {
        for outcome in ["failure", "build", "test", "cancelled", "unknown"] {
            let check = Check(result: .success, outputs: ["outcome": outcome])

            XCTAssertThrowsError(try Attempt.verify(["first": check, "second": success]))
            XCTAssertThrowsError(try Attempt.verify(["first": abandoned, "second": check, "third": success]))
        }
    }

    func testJobFailureAfterStepSuccessFails() {
        let failed = Check(result: .failure, outputs: ["outcome": "success"])

        XCTAssertThrowsError(try Attempt.verify(["first": failed]))
    }

    func testLintGateRequiresFormattingForCodeChangesOnly() {
        let code = Check(result: .success, outputs: ["code": "true"])
        let docs = Check(result: .success, outputs: ["code": "false"])

        XCTAssertNoThrow(try Gate.lint.verify(["scope": code, "format": success]))
        XCTAssertNoThrow(try Gate.lint.verify(["scope": docs, "format": skipped]))
        XCTAssertNoThrow(try Gate.lint.verify(["scope": code, "format": skipped], draft: true))
        XCTAssertThrowsError(try Gate.lint.verify(["scope": code, "format": abandoned]))
        XCTAssertThrowsError(try Gate.lint.verify(["scope": code, "format": skipped]))
        XCTAssertThrowsError(try Gate.lint.verify(["scope": success, "format": skipped]))
        XCTAssertThrowsError(try Gate.api.verify(["scope": code, "lint": success, "model-versions": success]))
        XCTAssertThrowsError(try Gate.lint.verify(["scope": abandoned], draft: true))
    }
}
