import Foundation

func breakages(api: String, abi: String) -> [String] {
    let changes = api.components(separatedBy: "\n").filter {
        !$0.isEmpty && !($0.hasPrefix("/*") && $0.hasSuffix("*/"))
    }

    // Only the ABI diff shows declarations that became async.
    let asyncChanges = abi.components(separatedBy: "\n").compactMap { line -> String? in
        let parts = line.components(separatedBy: " has mangled name changing from ")
        let names = line.components(separatedBy: "'")

        guard parts.count == 2, names.count >= 5 else {
            return nil
        }

        let old = names[1].components(separatedBy: " async").count
        let new = names[3].components(separatedBy: " async").count

        guard new > old, !changes.contains(where: { $0.hasPrefix(parts[0] + " ") }) else {
            return nil
        }

        return parts[0] + " is now async"
    }

    return changes + asyncChanges
}

func compareAPI() throws {
    func diagnose(_ flags: [String]) throws -> String {
        let file = files.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? files.removeItem(at: file) }

        try run(
            "xcrun",
            ["swift-api-digester", "-diagnose-sdk"] + flags + [
                "-input-paths", "/tmp/baseline.json", "-input-paths", "/tmp/current.json", "-o", file.path,
            ])

        return try String(contentsOf: file, encoding: .utf8)
    }

    let changes = try breakages(api: diagnose([]), abi: diagnose(["-abi"]))

    guard !changes.isEmpty else {
        return
    }

    let report = changes.joined(separator: "\n")
    print(report)

    try summary("### API broken against the base branch\n```\n\(report)\n```")

    guard env["BREAKING"] == "true" else {
        throw Failure("For an intentional major release, add the api-breaking label and re-run this job.")
    }
}
