import Foundation

func lint() throws {
    let version = try read("swift-format", ["--version"])
    print("swift-format \(version)")

    do {
        try run("swift-format", ["lint", "--strict", "--recursive", "Sources", "Tests"])
    } catch {
        let fix = "swift-format format --in-place --recursive Sources Tests"

        try summary("### swift-format \(version) failed\nRun locally with the same version\n```\n\(fix)\n```")

        throw Failure("Formatting failed. Run \(fix) with swift-format \(version).")
    }
}
