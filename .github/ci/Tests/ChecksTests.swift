import XCTest

@testable import ci

final class ChecksTests: XCTestCase {
    let success = Check(result: .success, outputs: nil)
    let skipped = Check(result: .skipped, outputs: nil)
    let failed = Check(result: .failure, outputs: nil)

    func testEventsWithoutDiffRunAllChecks() throws {
        for event in [WorkflowEvent.workflowDispatch, .repositoryDispatch, .schedule] {
            XCTAssertNil(try event.changedPaths)
        }
    }

    func testMatrix() throws {
        let legs = [20, 19, 21, 22].map {
            Matrix.Leg(ios: $0, os: "mac", device: "phone", runtime: nil, preview: $0 == 22, minutes: nil)
        }

        let pullRequest = try Matrix(for: .pullRequest, legs: legs)
        XCTAssertEqual(pullRequest.ios, [19, 21])
        XCTAssertEqual(pullRequest.include.map(\.ios), pullRequest.ios)
        XCTAssertEqual(pullRequest.configuration, ["Debug"])

        let push = try Matrix(for: .push, legs: legs)
        XCTAssertEqual(push.ios, [21])
        XCTAssertEqual(push.include.map(\.ios), push.ios)
        XCTAssertEqual(push.configuration, ["Debug"])

        let release = try Matrix(for: .workflowDispatch, legs: legs)
        XCTAssertEqual(release.ios, legs.map(\.ios))
        XCTAssertEqual(release.include.map(\.ios), release.ios)
        XCTAssertEqual(release.configuration, ["Release"])
    }

    func testSingleStableVersionRunsOnce() throws {
        let leg = Matrix.Leg(ios: 20, os: "mac", device: "phone", runtime: nil, preview: nil, minutes: nil)

        XCTAssertEqual(try Matrix(for: .pullRequest, legs: [leg]).ios, [20])
        XCTAssertThrowsError(try Matrix(for: .push, legs: [leg, leg]))
    }

    func testPreviewCannotReplaceStableCoverage() {
        let preview = Matrix.Leg(ios: 21, os: "mac", device: "phone", runtime: nil, preview: true, minutes: nil)

        XCTAssertThrowsError(try Matrix(for: .workflowDispatch, legs: [preview]))
        XCTAssertThrowsError(try Matrix(for: .pullRequest, legs: []))
    }

    func testDraftStillRequiresScope() {
        XCTAssertThrowsError(try Gate.tests.verify(["scope": failed], draft: true))
        XCTAssertNoThrow(try Gate.tests.verify(["scope": success], draft: true))
    }

    func testAPIGate() {
        var checks = ["lint": success, "model-versions": success]
        checks["scope"] = Check(result: .success, outputs: ["code": "true", "api": "false"])
        XCTAssertNoThrow(try Gate.api.verify(checks))
        checks["scope"] = Check(result: .success, outputs: ["code": "true", "api": "true"])
        XCTAssertThrowsError(try Gate.api.verify(checks))
        checks["api-breakage"] = success
        XCTAssertNoThrow(try Gate.api.verify(checks))
        checks["model-versions"] = skipped
        XCTAssertThrowsError(try Gate.api.verify(checks))
    }

    func testContractGate() {
        let unchanged = Check(result: .success, outputs: ["backend": "false"])
        let changed = Check(result: .success, outputs: ["backend": "true"])

        XCTAssertNoThrow(try Gate.contract.verify(["changes": unchanged, "contract": skipped]))
        XCTAssertNoThrow(try Gate.contract.verify(["changes": changed, "contract": skipped], draft: true))
        XCTAssertThrowsError(try Gate.contract.verify(["changes": changed, "contract": skipped]))
        XCTAssertThrowsError(try Gate.contract.verify(["changes": success, "contract": skipped]))
        XCTAssertThrowsError(try Gate.contract.verify(["changes": failed, "contract": skipped]))
        XCTAssertThrowsError(try Gate.contract.verify(["changes": success, "contract": failed]))
    }

    func testModels() {
        let pointer = "M\t\(modelDirectory)/.xccurrentversion"
        let nine = "A\t\(modelDirectory)/ScoutModel 9.xcdatamodel/contents"
        let ten = "A\t\(modelDirectory)/ScoutModel 10.xcdatamodel/contents"
        let diff = [pointer, nine, ten].joined(separator: "\n")

        XCTAssertNoThrow(try validateModels(diff) { "ScoutModel 10.xcdatamodel" })
        XCTAssertThrowsError(try validateModels(diff) { "ScoutModel 9.xcdatamodel" })
        XCTAssertThrowsError(try validateModels(pointer) { "ScoutModel 8.xcdatamodel" })
        XCTAssertThrowsError(try validateModels(nine) { nil })
        XCTAssertThrowsError(try validateModels("D\t\(modelDirectory)/.xccurrentversion") { nil })
        XCTAssertThrowsError(try validateModels("M\t\(modelDirectory)/ScoutModel.xcdatamodel/contents") { nil })
    }

    func testBreakages() {
        let abi = "func foo() has mangled name changing from 'foo()' to 'foo() async'"
        XCTAssertEqual(breakages(api: "/* Changes */\n", abi: abi), ["func foo() is now async"])
        let removed = "func foo() has been removed"
        XCTAssertEqual(breakages(api: removed, abi: abi), [removed])
    }

    func testInternalDeclarations() throws {
        let input: Object = ["children": [["isInternal": true], ["children": [["isInternal": true]]]]]
        let output = try XCTUnwrap(publicAPI(input) as? [String: [[String: [Object]]]])
        XCTAssertEqual(output["children"]?.count, 1)
        XCTAssertEqual(output["children"]?.first?["children"]?.count, 0)
    }
}
