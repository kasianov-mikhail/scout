import Foundation

enum FailureKind: String {
    case build, test, infrastructure

    init?(build: CheckStatus?, test: CheckStatus?, failed: Int, log: String) {
        if test == .failure {
            let timeout =
                #"(?m)^\s*xctest \([0-9]+\) encountered an error \("#
                + #"The test runner hung before establishing connection\.\)\s*$"#

            if failed == 1 && log.range(of: timeout, options: .regularExpression) != nil {
                self = .infrastructure
            } else {
                self = failed > 0 ? .test : .infrastructure
            }
        } else if build == .success && test == .success {
            return nil
        } else {
            self = build == .failure ? .build : .infrastructure
        }
    }
}

func classify() throws {
    let build = env["BUILD"].flatMap(CheckStatus.init(rawValue:))
    let test = env["TEST"].flatMap(CheckStatus.init(rawValue:))
    let failed = test == .failure ? (try? TestSummary.load("/tmp/test.xcresult").failedTests) : nil

    let path = try required("RUNNER_TEMP") + "/scout-ios-tests.log"

    let log = failed == 1 ? try? String(contentsOfFile: path, encoding: .utf8) : nil

    if let kind = FailureKind(build: build, test: test, failed: failed ?? 0, log: log ?? "") {
        try output("kind", kind.rawValue)
    }
}
