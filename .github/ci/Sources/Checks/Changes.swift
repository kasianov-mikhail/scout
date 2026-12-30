import Foundation

enum WorkflowEvent: String {
    case pullRequest = "pull_request"
    case push
    case workflowDispatch = "workflow_dispatch"
    case repositoryDispatch = "repository_dispatch"
    case schedule

    var configuration: String {
        switch self {
        case .pullRequest, .push:
            "Debug"
        case .workflowDispatch, .repositoryDispatch, .schedule:
            "Release"
        }
    }

    func versions(in legs: [Matrix.Leg]) throws -> [Int] {
        let versions = legs.map(\.ios)

        guard Set(versions).count == versions.count else {
            throw Failure("Each iOS version must appear only once.")
        }

        let stable = legs.filter { $0.preview != true }.map(\.ios)

        guard let minimum = stable.min(), let latest = stable.max() else {
            throw Failure("The iOS matrix needs a non-preview version.")
        }

        return switch self {
        case .pullRequest:
            versions.filter { $0 == minimum || $0 == latest }
        case .push:
            [latest]
        case .workflowDispatch, .repositoryDispatch, .schedule:
            versions
        }
    }

    static var current: WorkflowEvent {
        get throws {
            let name = try required("GITHUB_EVENT_NAME")

            guard let event = WorkflowEvent(rawValue: name) else {
                throw Failure("Unknown workflow event: \(name)")
            }

            return event
        }
    }

    func detectChanges(server: Bool) throws {
        let paths = try changedPaths

        if server {
            let filter = try NSRegularExpression(pattern: required("PATTERN"))

            try output("backend", String(paths?.contains(where: filter.matchesPath) ?? true))
            return
        }

        let source = try NSRegularExpression(pattern: #"^(Sources/|Package(@swift-[0-9.]+)?\.swift$|\.github/)"#)
        let api = paths?.contains(where: source.matchesPath) ?? true
        let tests = paths?.contains { $0.hasPrefix("Tests/") || $0 == ".swift-format" } ?? false

        try output("code", String(api || tests))
        try output("api", String(api))
        try output("legs", json(Matrix(for: self, legs: Matrix.configured)))
    }

    // A missing comparison must run all checks, unlike an empty diff.
    var changedPaths: [String]? {
        get throws {
            let base: String
            let head: String

            switch self {
            case .pullRequest:
                base = try required("BASE_SHA")
                head = try required("HEAD_SHA")
            case .push:
                base = env["BEFORE_SHA"] ?? ""
                head = "HEAD"
            case .workflowDispatch, .repositoryDispatch, .schedule:
                return nil
            }

            for revision in [base, head] {
                guard !revision.isEmpty else {
                    return nil
                }
                do {
                    _ = try read("git", ["cat-file", "-e", "\(revision)^{commit}"])
                } catch {
                    return nil
                }
            }

            let diff = try read("git", ["diff", "--name-only", "--no-renames", "-z", "\(base)...\(head)"])
            let paths = diff.split(separator: "\0").map(String.init)
            print(paths.joined(separator: "\n"))

            return paths
        }
    }
}

extension NSRegularExpression {
    func matchesPath(_ path: String) -> Bool {
        firstMatch(in: path, range: NSRange(path.startIndex..., in: path)) != nil
    }
}

func checkWire() throws {
    let filter = try NSRegularExpression(pattern: required("PATTERN"))
    let symbols = Set(["HTTPDatabase", "HTTPQuery", "HTTPRecord", "RecordChunk", "RecordCursor"])
    var missing = symbols
    let declaration = try NSRegularExpression(pattern: #"(?:struct|enum|class) +(\w+)\b"#)
    let paths = try read("git", ["ls-files", "-z", "Sources"]).split(separator: "\0")

    for path in paths.map(String.init) where path.hasSuffix(".swift") {
        let source = try String(contentsOfFile: path, encoding: .utf8) as NSString
        let matches = declaration.matches(in: source as String, range: NSRange(location: 0, length: source.length))

        for match in matches {
            let name = source.substring(with: match.range(at: 1))

            if symbols.contains(name) {
                guard filter.matchesPath(path) else {
                    throw Failure("Server PATTERN misses \(path)")
                }

                missing.remove(name)
            }
        }
    }

    guard missing.isEmpty else {
        throw Failure("Missing wire declarations: \(missing.sorted())")
    }
}
