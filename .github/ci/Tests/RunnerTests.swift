import XCTest

@testable import ci

final class RunnerTests: XCTestCase {
    func testContractRequiresPassingTests() throws {
        XCTAssertThrowsError(try TestSummary(passedTests: nil, failedTests: nil).verifyContract())
        XCTAssertThrowsError(try TestSummary(passedTests: 0, failedTests: 0).verifyContract())
        try TestSummary(passedTests: 1, failedTests: 0).verifyContract()
    }

    func testRunnerFailures() {
        let timeout = "  xctest (123) encountered an error (The test runner hung before establishing connection.)\n"
        XCTAssertNil(FailureKind(build: .success, test: .success, failed: 0, log: ""))
        XCTAssertEqual(FailureKind(build: .failure, test: .skipped, failed: 0, log: ""), .build)
        XCTAssertEqual(FailureKind(build: .success, test: .failure, failed: 0, log: ""), .infrastructure)
        XCTAssertEqual(FailureKind(build: .success, test: .failure, failed: 1, log: timeout), .infrastructure)
        XCTAssertEqual(FailureKind(build: .success, test: .failure, failed: 2, log: timeout), .test)
        XCTAssertEqual(FailureKind(build: .success, test: .failure, failed: 1, log: "other"), .test)
    }

    func testSimulatorSelection() throws {
        let list: Runtimes = try decode(
            """
            {"runtimes":[
              {"platform":"iOS","identifier":"a","version":"17.4","isAvailable":true,"supportedDeviceTypes":[{"name":"phone"}]},
              {"platform":"iOS","identifier":"b","version":"17.5","isAvailable":true,"supportedDeviceTypes":[{"name":"phone"}]},
              {"platform":"iOS","identifier":"c","version":"17.6","isAvailable":false,"supportedDeviceTypes":[{"name":"phone"}]}
            ]}
            """)
        XCTAssertEqual(list.identifier(ios: "17", device: "phone"), "b")
        XCTAssertNil(list.identifier(ios: "17", device: "tablet"))
        XCTAssertNil(list.identifier(ios: "1", device: "phone"))
    }
}
