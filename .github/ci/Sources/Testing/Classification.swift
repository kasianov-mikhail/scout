import Foundation

func failureKind(build: String?, test: String?, failed: Int, log: String) -> String? {
    if test == "failure" {
        let timeout =
            #"(?m)^\s*xctest \([0-9]+\) encountered an error \("#
            + #"The test runner hung before establishing connection\.\)\s*$"#

        if failed == 1 && log.range(of: timeout, options: .regularExpression) != nil {
            return "infrastructure"
        }

        return failed > 0 ? "test" : "infrastructure"
    }

    if build == "success" && test == "success" {
        return nil
    }

    return build == "failure" ? "build" : "infrastructure"
}

func classify() throws {
    let test = env["TEST"]
    let failed = test == "failure" ? (try? TestSummary.load("/tmp/test.xcresult").failedTests) : nil

    let path = try required("RUNNER_TEMP") + "/scout-ios-tests.log"

    let log = failed == 1 ? try? String(contentsOfFile: path, encoding: .utf8) : nil

    if let kind = failureKind(build: env["BUILD"], test: test, failed: failed ?? 0, log: log ?? "") {
        try output("kind", kind)
    }
}
