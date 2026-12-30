import XCTest

@testable import ci

final class RecoveryTests: XCTestCase {
    let matrix = Matrix(configuration: ["Debug"], ios: [16, 17], include: [])

    func testEveryVersionMustPass() throws {
        let recovered = RunJobs.Job(name: "tests / test-ios-16 (Debug) / verdict", conclusion: .success)
        let first = RunJobs.Job(name: "tests / test-ios-17 (Debug) / first", conclusion: .success)
        let skipped = RunJobs.Job(name: "tests / test-ios-17 (Debug) / verdict", conclusion: .skipped)

        XCTAssertNoThrow(try RunJobs(jobs: [recovered, first, skipped]).verify("tests", legs: json(matrix)))
        XCTAssertThrowsError(try RunJobs(jobs: [recovered, skipped]).verify("tests", legs: json(matrix)))
        XCTAssertThrowsError(try RunJobs(jobs: [recovered, first]).verify("tests", legs: json(matrix)))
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
