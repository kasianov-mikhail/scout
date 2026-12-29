import Foundation

func github(_ path: String, options: [String] = []) throws -> String {
    try read("gh", ["api", "repos/\(required("GITHUB_REPOSITORY"))/\(path)"] + options)
}

struct Jobs: Decodable {
    struct Job: Decodable {
        struct Step: Decodable {
            let name: String
            let conclusion: String?
        }

        let conclusion: String?
        let runner_name: String?
        let steps: [Step]?
    }

    let jobs: [Job]

    var shouldRetry: Bool {
        var lostRunner = false

        for job in jobs where !["success", "skipped", "neutral"].contains(job.conclusion ?? "") {
            let steps = job.steps ?? []

            if steps.isEmpty || (job.runner_name ?? "").isEmpty {
                lostRunner = true
            }

            for step in steps where step.conclusion == "failure" {
                if step.name == "Report an infrastructure failure" {
                    lostRunner = true
                } else if !step.name.hasPrefix("Require the") {
                    return false
                }
            }
        }

        return lostRunner
    }
}

func retry() throws {
    let path = "actions/runs/\(try required("RUN_ID"))"
    let jobs: Jobs = try decode(github(path + "/jobs?per_page=100"))

    guard jobs.shouldRetry else {
        return print("No isolated runner failure to retry.")
    }

    print("Retrying failed jobs for \(path)")
    _ = try github(path + "/rerun-failed-jobs", options: ["--method", "POST"])
}

func labels() throws {
    struct PR: Decodable {
        struct Label: Decodable {
            let name: String
        }

        let labels: [Label]
    }

    let pr: PR = try decode(github("pulls/\(required("PR"))"))

    let names = pr.labels.map(\.name)
    let skip = names.contains("api-baseline-unbuildable")

    if skip {
        try summary("Skipping API comparison because the base is labelled api-baseline-unbuildable.")
    }

    try output("acknowledged", String(skip))
    try output("breaking", String(names.contains("api-breaking")))
}
