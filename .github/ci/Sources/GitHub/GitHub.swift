import Foundation

func github(_ path: String, options: [String] = []) throws -> String {
    try read("gh", ["api", "repos/\(required("GITHUB_REPOSITORY"))/\(path)"] + options)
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
