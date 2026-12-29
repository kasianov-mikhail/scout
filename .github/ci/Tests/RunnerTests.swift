import XCTest

@testable import ci

final class RunnerTests: XCTestCase {
    func testRunnerFailures() {
        let timeout = "  xctest (123) encountered an error (The test runner hung before establishing connection.)\n"
        XCTAssertNil(failureKind(build: "success", test: "success", failed: 0, log: ""))
        XCTAssertEqual(failureKind(build: "failure", test: "skipped", failed: 0, log: ""), "build")
        XCTAssertEqual(failureKind(build: "success", test: "failure", failed: 0, log: ""), "infrastructure")
        XCTAssertEqual(failureKind(build: "success", test: "failure", failed: 1, log: timeout), "infrastructure")
        XCTAssertEqual(failureKind(build: "success", test: "failure", failed: 2, log: timeout), "test")
        XCTAssertEqual(failureKind(build: "success", test: "failure", failed: 1, log: "other"), "test")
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

    func testTraceFilters() throws {
        let event = #"{"event":{"unlink":{"target":{"path":"/ScoutTests/Seed.sqlite"}}},"process":{"audit_token":{"pid":42}}}"#
        let record = try XCTUnwrap(endpointEvent(event))
        XCTAssertTrue(record.contains("\"pid\":42"))
        XCTAssertNil(endpointEvent(event.replacingOccurrences(of: "ScoutTests", with: "Other")))
        XCTAssertNil(kernelEvent("read ScoutModel.sqlite"))
        XCTAssertNotNil(kernelEvent("unlink ScoutModel.sqlite"))
    }
}
