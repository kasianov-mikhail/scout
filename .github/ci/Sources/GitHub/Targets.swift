import Foundation

struct PullRequest: Decodable {
    struct Base: Decodable {
        let ref: String
    }

    let base: Base
}

func targets() throws {
    let pulls = try github("pulls?state=open&per_page=100", options: ["--paginate", "--slurp"])
    let pages: [[PullRequest]] = try decode(pulls)

    let names = Set(pages.joined().map { $0.base.ref }).union(["main"])
    let refs = names.sorted().map { "refs/heads/" + $0 }
    try json(refs).write(toFile: "targets.json", atomically: true, encoding: .utf8)
}

typealias Object = [String: Any]

func protect() throws {
    let path = "rulesets/\(try required("RULESET_ID"))"

    let data = Data(try github(path).utf8)
    let targets: [String] = try decode(String(contentsOfFile: "targets.json", encoding: .utf8))

    let rules = try JSONSerialization.jsonObject(with: data) as? Object

    guard var conditions = rules?["conditions"] as? Object, var refs = conditions["ref_name"] as? Object else {
        throw Failure("Ruleset is missing ref_name conditions")
    }

    if (refs["include"] as? [String])?.sorted() == targets {
        return
    }

    refs["include"] = targets
    conditions["ref_name"] = refs
    let body = try JSONSerialization.data(withJSONObject: ["conditions": conditions])
    try body.write(to: URL(fileURLWithPath: "conditions.json"))

    _ = try github(path, options: ["--method", "PUT", "--input", "conditions.json", "--silent"])
}

func retarget() throws {
    struct Event: Decodable {
        let event: String
        let created_at: String?
    }

    struct Runs: Decodable {
        struct Run: Decodable {
            let created_at: String
        }

        let workflow_runs: [Run]
    }

    guard try required("ACTION") == "edited" else {
        return print("This event starts CI against the current base.")
    }

    let head = try required("HEAD_SHA")

    if (env["FROM"] ?? "").isEmpty {
        let path = "issues/\(try required("PR"))/timeline?per_page=100"
        let pages: [[Event]] = try decode(github(path, options: ["--paginate", "--slurp"]))

        let changes = pages.joined().filter {
            $0.event == "base_ref_changed" || $0.event == "automatic_base_change_succeeded"
        }

        guard let changed = changes.compactMap(\.created_at).max() else {
            return print("The base never changed.")
        }

        let query = "actions/workflows/ci.yml/runs?event=pull_request&head_sha=\(head)&per_page=1"
        let runs: Runs = try decode(github(query))

        if let ran = runs.workflow_runs.first?.created_at, ran > changed {
            return print("CI started after the latest base change.")
        }
    }

    let message = "Push a commit to run CI and Server against the new base. Re-running keeps the old base."

    try summary("### CI ran against an old base\n\(message)")

    throw Failure(message)
}
