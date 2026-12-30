import Foundation

var apiKey: String {
    get throws {
        let revision = try required("BASE_SHA")
        let tree = try read("git", ["ls-tree", revision])

        let sources = tree.split(separator: "\n").filter {
            $0.range(of: #"\t(Sources|Package(@swift-[0-9.]+)?\.swift)$"#, options: .regularExpression) != nil
        }

        guard !sources.isEmpty else {
            throw Failure("No package sources found at \(revision)")
        }

        let paths = ["API/DumpMode", "API/Manifest", "Support/Process", "Support/Xcode"]
        let scripts = paths.map { ".github/ci/Sources/\($0).swift" }
        let tools = try read("git", ["hash-object"] + scripts)
        let contents = sources.joined(separator: "\n") + "\n" + tools

        let input = files.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? files.removeItem(at: input) }

        try contents.write(to: input, atomically: true, encoding: .utf8)

        let hash = try read("git", ["hash-object", input.path])

        return "api-baseline-\(try required("TOOLCHAIN"))-\(hash)"
    }
}

func publicAPI(_ value: Any) -> Any {
    if let array = value as? [Any] {
        return array.filter { ($0 as? Object)?["isInternal"] as? Bool != true }.map(publicAPI)
    }

    if let object = value as? Object {
        return object.mapValues(publicAPI)
    }

    return value
}

enum DumpMode {
    case dump, current, baseline

    func exportAPI() throws {
        let derived =
            switch self {
            case .dump:
                "/tmp/dd"
            case .current:
                "/tmp/dd-current"
            case .baseline:
                "/tmp/dd-baseline"
            }

        if self == .baseline {
            try run("git", ["worktree", "add", "/tmp/baseline", required("BASE_SHA")])

            guard files.changeCurrentDirectoryPath("/tmp/baseline") else {
                throw Failure("Cannot open the baseline checkout")
            }
        }

        do {
            try run(
                "xcodebuild",
                packageArguments + [
                    "-destination", "generic/platform=iOS Simulator",
                    "-derivedDataPath", derived, "-quiet", "build",
                ])
        } catch {
            if self == .baseline {
                throw Failure("Base build failed. Fix the base or acknowledge it with api-baseline-unbuildable.")
            }

            throw error
        }

        let manifest: Manifest = try decode(read("swift", ["package", "dump-package"]))
        let dump = files.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? files.removeItem(at: dump) }

        let arguments = try manifest.arguments(derived: derived)
        try run("xcrun", ["swift-api-digester", "-dump-sdk", "-o", dump.path] + arguments)

        let raw = try JSONSerialization.jsonObject(with: Data(contentsOf: dump))

        let filtered = publicAPI(raw)

        let root = (filtered as? Object)?["ABIRoot"] as? Object
        let children = root?["children"] as? [Object] ?? []

        guard children.contains(where: { $0["declKind"] as? String != "Import" }) else {
            throw Failure("The public API dump is empty.")
        }

        let path = self == .current ? "/tmp/current.json" : "/tmp/baseline.json"
        try JSONSerialization.data(withJSONObject: filtered).write(to: URL(fileURLWithPath: path))
    }
}
