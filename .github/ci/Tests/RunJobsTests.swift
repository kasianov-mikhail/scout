import XCTest

@testable import ci

final class RunJobsTests: XCTestCase {
    let matrix = Matrix(configuration: ["Debug"], ios: [16, 17], include: [])

    func testCancelledCheckRequiresSuccessfulVerdict() {
        let scope = Check(result: .success, outputs: ["code": "true"])
        let cancelled = Check(result: .cancelled, outputs: nil)
        let checks = ["scope": scope, "format": cancelled]
        let attempts = [
            RunJobs.Job(name: "format / first", conclusion: .cancelled),
            RunJobs.Job(name: "format / second", conclusion: .success),
        ]
        let verdict = RunJobs.Job(name: "format / verdict", conclusion: .success)

        XCTAssertNoThrow(try Gate.lint.verify(checks) { RunJobs(jobs: attempts + [verdict]) })
        XCTAssertThrowsError(try Gate.lint.verify(checks) { RunJobs(jobs: attempts) })
        XCTAssertThrowsError(
            try Gate.lint.verify(["scope": cancelled]) {
                XCTFail("Scope has no retry verdict.")
                return RunJobs(jobs: [])
            }
        )
    }

    func testInterruptedMatrixRequiresEverySelectedVersion() throws {
        let scope = Check(result: .success, outputs: ["code": "true", "legs": try json(matrix)])
        let passed = Check(result: .success, outputs: nil)
        let first = RunJobs.Job(name: "tests / test-ios-16 (Debug) / verdict", conclusion: .success)
        let second = RunJobs.Job(name: "tests / test-ios-17 (Debug) / verdict", conclusion: .success)

        for status in [CheckStatus.cancelled, .abandoned] {
            let tests = Check(result: status, outputs: nil)
            let checks = ["scope": scope, "lint": passed, "model-versions": passed, "tests": tests]

            XCTAssertThrowsError(try Gate.tests.verify(checks) { RunJobs(jobs: [first]) })
            try Gate.tests.verify(checks) { RunJobs(jobs: [first, second]) }
        }
    }

    func testEveryVersionMustPass() throws {
        let recovered = RunJobs.Job(name: "tests / test-ios-16 (Debug) / verdict", conclusion: .success)
        let first = RunJobs.Job(name: "tests / test-ios-17 (Debug) / first", conclusion: .success)
        let skipped = RunJobs.Job(name: "tests / test-ios-17 (Debug) / verdict", conclusion: .skipped)

        XCTAssertNoThrow(try RunJobs(jobs: [recovered, first, skipped]).verify("tests", matrix: matrix))
        XCTAssertThrowsError(try RunJobs(jobs: [recovered, skipped]).verify("tests", matrix: matrix))
        XCTAssertThrowsError(try RunJobs(jobs: [recovered, first]).verify("tests", matrix: matrix))
        XCTAssertThrowsError(try RunJobs(jobs: [recovered, first, skipped]).verify("tests"))
    }

    func testRejectedAndIncompleteVerdictsBlockTheGate() {
        for conclusion: CheckStatus? in [.failure, .cancelled, .skipped, nil] {
            let verdict = RunJobs.Job(name: "api-breakage / verdict", conclusion: conclusion)

            XCTAssertThrowsError(try RunJobs(jobs: [verdict]).verify("api-breakage"))
        }
    }

    func testUnknownConclusionCannotRecoverCheck() throws {
        let jobs: RunJobs = try decode(#"{"jobs":[{"name":"api-breakage / verdict","conclusion":"unexpected"}]}"#)

        XCTAssertEqual(jobs.jobs.first?.conclusion, .unknown)
        XCTAssertThrowsError(try jobs.verify("api-breakage"))
    }

    func testRecoveredCheck() throws {
        let verdict = RunJobs.Job(name: "api-breakage / verdict", conclusion: .success)

        XCTAssertNoThrow(try RunJobs(jobs: [verdict]).verify("api-breakage"))
        XCTAssertThrowsError(try RunJobs(jobs: [verdict]).verify("contract"))
    }
}
