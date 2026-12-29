import Foundation

let packageArguments = ["-scheme", "Scout-Package", "-clonedSourcePackagesDirPath", "/tmp/spm", "-skipMacroValidation"]

var toolchain: String {
    get throws {
        let version = try read("xcodebuild", ["-version"])

        let id = version.replacingOccurrences(of: " ", with: "-")
            .replacingOccurrences(of: "[^A-Za-z0-9.-]", with: "", options: .regularExpression)

        guard !id.isEmpty else {
            throw Failure("Could not read the Xcode version for the cache key.")
        }

        return id
    }
}

func lint() throws {
    let pinned = try required("PINNED_XCODE")

    guard files.fileExists(atPath: pinned) else {
        let installed = try files.contentsOfDirectory(atPath: "/Applications").filter { $0.hasPrefix("Xcode") }

        throw Failure("Missing \(pinned). Available Xcodes: \(installed)")
    }

    setenv("DEVELOPER_DIR", pinned, 1)

    let version = try read("xcodebuild", ["-version"])
    print(version)
    try run("xcrun", ["swift-format", "--version"])

    do {
        try run("xcrun", ["swift-format", "lint", "--strict", "--recursive", "Sources", "Tests"])
    } catch {
        let fix = "xcrun swift-format format --in-place --recursive Sources Tests"

        try summary("### swift-format failed\nRun locally with \(version)\n```\n\(fix)\n```")

        throw Failure("Formatting failed. Run \(fix) with \(pinned)")
    }
}

func loggedBuild(_ arguments: [String], log: String) throws {
    let process = Process("xcodebuild", arguments)

    let pipe = Pipe()
    process.standardOutput = pipe
    process.standardError = pipe
    let url = URL(fileURLWithPath: log)
    try Data().write(to: url)

    let file = try FileHandle(forWritingTo: url)
    defer { try? file.close() }

    try process.run()

    while true {
        let data = pipe.fileHandleForReading.availableData

        guard !data.isEmpty else {
            break
        }

        FileHandle.standardOutput.write(data)
        try file.write(contentsOf: data)
    }

    try process.check()
}

func ios(test: Bool) throws {
    let device = try required("DEVICE_ID")

    let arguments =
        packageArguments + [
            "-configuration", try required("CONFIGURATION"),
            "ENABLE_TESTABILITY=YES", "COPY_PHASE_STRIP=NO", "-destination", "platform=iOS Simulator,id=\(device)",
        ]

    guard test else {
        return try run("xcodebuild", arguments + ["build-for-testing"])
    }

    let temp = try required("RUNNER_TEMP")
    let trace = env["TRACE_SQLITE"] == "true" ? Trace(temp: temp, device: device) : nil
    defer { trace?.stop() }

    try loggedBuild(
        arguments + [
            "-parallel-testing-enabled", "NO", "-resultBundlePath", "/tmp/test.xcresult", "test-without-building",
        ], log: temp + "/scout-ios-tests.log")
}
