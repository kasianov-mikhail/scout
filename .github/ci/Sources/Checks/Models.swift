import Foundation

let modelDirectory = "Sources/Scout/Persistence/ScoutModel.xcdatamodeld"

func checkModels() throws {
    let range = "origin/\(try required("GITHUB_BASE_REF"))...HEAD"
    let diff = try read("git", ["diff", "--name-status", "--no-renames", range, "--", modelDirectory])
    print(diff)

    try validateModels(diff) {
        let data = try Data(contentsOf: URL(fileURLWithPath: modelDirectory + "/.xccurrentversion"))
        let plist = try PropertyListDecoder().decode([String: String].self, from: data)

        return plist["_XCCurrentVersionName"]
    }
}

func validateModels(_ diff: String, current: () throws -> String?) throws {
    var changed = false
    var added = Set<String>()

    for line in diff.split(separator: "\n") {
        let fields = line.split(separator: "\t", maxSplits: 1)
        let path = String(fields[1])

        if path == modelDirectory + "/.xccurrentversion" {
            guard fields[0] != "D" else {
                throw Failure("Restore .xccurrentversion and point it to the newest model.")
            }

            changed = true
        } else if fields[0] != "A" {
            throw Failure("Published model versions are immutable. Add a new version instead of changing \(path).")
        } else if let model = path.split(separator: "/").first(where: { $0.hasSuffix(".xcdatamodel") }) {
            added.insert(String(model))
        }
    }

    guard changed || !added.isEmpty else {
        return
    }

    let newest = added.max { $0.compare($1, options: .numeric) == .orderedAscending }

    guard changed, let name = try current(), name == newest else {
        throw Failure("Set .xccurrentversion to the newest newly added model: \(newest ?? "none added").")
    }
}
