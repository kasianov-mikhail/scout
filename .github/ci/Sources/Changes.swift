import Foundation

func detectChanges(server: Bool) throws {
    let event = try required("GITHUB_EVENT_NAME")
    let paths = try changedPaths(event: event)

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
    try output("legs", json(Matrix.configured.filtered(for: event)))
}

// A missing comparison must run all checks, unlike an empty diff.
func changedPaths(event: String) throws -> [String]? {
    let base: String
    let head: String

    switch event {
    case "pull_request":
        base = try required("BASE_SHA")
        head = try required("HEAD_SHA")
    case "push":
        base = env["BEFORE_SHA"] ?? ""
        head = "HEAD"
    default:
        return nil
    }

    for revision in [base, head] {
        guard !revision.isEmpty, (try? read("git", ["cat-file", "-e", "\(revision)^{commit}"])) != nil else {
            return nil
        }
    }

    let diff = try read("git", ["diff", "--name-only", "--no-renames", "-z", "\(base)...\(head)"])
    let paths = diff.split(separator: "\0").map(String.init)
    print(paths.joined(separator: "\n"))

    return paths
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
