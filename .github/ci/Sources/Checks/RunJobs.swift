import Foundation

// Runner loss or a timeout can leave the aggregate abandoned or cancelled
// after a retry passes. Require evidence for every required leg.
struct RunJobs: Decodable {
    struct Job: Decodable {
        let name: String
        let conclusion: CheckStatus?
    }

    let jobs: [Job]

    static var current: RunJobs {
        get throws {
            let run = try required("GITHUB_RUN_ID")

            return try decode(github("actions/runs/\(run)/jobs?per_page=100"))
        }
    }

    func verify(_ check: String, matrix: Matrix? = nil) throws {
        guard check == "tests" else {
            return try verifyLeg(check)
        }

        guard let matrix else {
            throw Failure("Missing iOS matrix.")
        }

        let preview = matrix.include.filter { $0.preview == true }.map(\.ios)
        let versions = matrix.ios.filter { !preview.contains($0) }

        guard !versions.isEmpty, !matrix.configuration.isEmpty else {
            throw Failure("No required iOS tests in the matrix.")
        }

        for version in versions {
            for configuration in matrix.configuration {
                try verifyLeg("tests / test-ios-\(version) (\(configuration))")
            }
        }
    }

    private func verifyLeg(_ name: String) throws {
        func result(_ suffix: String) -> CheckStatus? {
            jobs.first { $0.name == "\(name) / \(suffix)" }?.conclusion
        }

        let verdict = result("verdict")

        guard verdict == .success || (verdict == .skipped && result(Attempt.first.rawValue) == .success) else {
            throw Failure("No successful result for \(name) after runner loss.")
        }

        print("Verified \(name) after runner loss.")
    }
}
