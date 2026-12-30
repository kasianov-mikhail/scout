import Foundation

struct Matrix: Codable {
    struct Leg: Codable {
        let ios: Int
        let os: String
        let device: String
        let runtime: String?
        let preview: Bool?
        let minutes: Int?
    }

    let configuration: [String]
    let ios: [Int]
    let include: [Leg]

    static var configured: [Leg] {
        get throws {
            try decode(String(contentsOfFile: ".github/matrix/ios.json", encoding: .utf8))
        }
    }
}

extension Matrix {
    init(for event: WorkflowEvent, legs: [Leg]) throws {
        let versions = try event.versions(in: legs)
        configuration = [event.configuration]
        ios = versions
        include = legs.filter { versions.contains($0.ios) }
    }
}

enum CheckStatus: String, Decodable {
    case success, failure, skipped, cancelled, abandoned, unknown

    init(from decoder: Decoder) throws {
        let value = try decoder.singleValueContainer().decode(String.self)
        self = CheckStatus(rawValue: value) ?? .unknown
    }
}

struct Check: Decodable {
    let result: CheckStatus
    let outputs: [String: String]?
}

enum Gate: String {
    case lint
    case tests = "tests-gate"
    case api = "api-gate"
    case contract = "contract-gate"

    func verify(_ checks: [String: Check], draft: Bool = false) throws {
        func require(_ key: String, allowingSkip: Bool = false) throws {
            let result = checks[key]?.result

            if result == .abandoned, ["tests", "format", "api-breakage", "contract"].contains(key) {
                return try RunJobs.current.verify(key, legs: checks["scope"]?.outputs?["legs"])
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
            for leg in try Matrix.configured where leg.preview == true {
                print("iOS \(leg.ios) is a preview and may fail.")
            }

            try require("tests")
        } else if scope?["api"] != "false" {
            try require("api-breakage")
        }

        print("Gate passes.")
    }
}
