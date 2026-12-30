import Foundation

enum Gate: String {
    case lint
    case tests = "tests-gate"
    case api = "api-gate"
    case contract = "contract-gate"

    func verify(_ checks: [String: Check], draft: Bool = false, jobs: () throws -> RunJobs = { try RunJobs.current }) throws {
        func require(_ key: String, allowingSkip: Bool = false, matrix: Matrix? = nil) throws {
            let result = checks[key]?.result
            let interrupted = result == .abandoned || result == .cancelled

            if interrupted, ["tests", "format", "api-breakage", "contract"].contains(key) {
                return try jobs().verify(key, matrix: matrix)
            }

            guard result == .success || (allowingSkip && result == .skipped) else {
                let status = result?.rawValue ?? "missing"
                throw Failure("\(key) did not pass (\(status)). Re-run jobs that lost their runner or were cancelled.")
            }
        }

        if self == .contract {
            try require("changes")
            let unchanged = checks["changes"]?.outputs?["backend"] == "false"

            try require("contract", allowingSkip: draft || unchanged)
            return
        }

        try require("scope")
        let scope = checks["scope"]?.outputs

        if draft || scope?["code"] == "false" {
            return print("Draft or no code changes.")
        }

        guard scope?["code"] == "true" else {
            throw Failure("Missing code change verdict.")
        }

        if self == .lint {
            return try require("format")
        }

        try require("lint")
        try require("model-versions", allowingSkip: self == .tests)

        if self == .tests {
            let matrix: Matrix = try decode(scope?["legs"] ?? "")

            for leg in matrix.include where leg.preview == true {
                print("iOS \(leg.ios) is a preview and may fail.")
            }

            try require("tests", matrix: matrix)
        } else if scope?["api"] != "false" {
            try require("api-breakage")
        }

        print("Gate passes.")
    }
}
