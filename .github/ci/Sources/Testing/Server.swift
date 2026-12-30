import Foundation

func postgres() throws {
    let formula = "postgresql@17"
    try run("brew", ["install", formula])

    let bin = try read("brew", ["--prefix", formula]) + "/bin/"
    try run("brew", ["services", "start", formula])

    let host = ["-h", "127.0.0.1"]

    for _ in 0..<30 {
        if (try? run(bin + "pg_isready", ["-q"] + host)) != nil {
            break
        }

        sleep(1)
    }

    try run(bin + "pg_isready", host)
    try run(bin + "psql", host + ["-d", "postgres", "-c", "CREATE ROLE scout LOGIN PASSWORD 'scout'"])
    try run(bin + "createdb", host + ["-O", "scout", "scout"])
}

func server() throws {
    let url = try required("TEST_RUNNER_SCOUT_SERVER_URL")

    guard files.changeCurrentDirectoryPath("scout-server") else {
        throw Failure("Missing scout-server checkout")
    }

    let log = URL(fileURLWithPath: "server.log")
    try Data().write(to: log)
    try run("swift", ["build"])

    let process = Process("nohup", ["swift", "run", "--skip-build"])
    process.standardInput = FileHandle.nullDevice
    process.standardOutput = try FileHandle(forWritingTo: log)
    process.standardError = process.standardOutput
    try process.run()

    for _ in 0..<60 where process.isRunning {
        if (try? run("curl", ["-fs", "-o", "/dev/null", url + "/healthz"])) != nil {
            return
        }

        sleep(1)
    }

    throw Failure("scout-server did not come up at \(url)")
}

func contract() throws {
    try run(
        "xcodebuild",
        packageArguments + [
            "-destination", "platform=macOS",
            "-only-testing:HostedConnectorTests/ServerContractTests",
            "-resultBundlePath", "TestResults.xcresult", "test",
        ])
}

struct TestSummary: Decodable {
    let passedTests: Int?
    let failedTests: Int?

    static func load(_ path: String) throws -> TestSummary {
        try decode(read("xcrun", ["xcresulttool", "get", "test-results", "summary", "--path", path, "--compact"]))
    }

    func verifyContract() throws {
        guard let passed = passedTests, passed > 0 else {
            throw Failure("No contract tests passed. Check SCOUT_SERVER_URL and the suite filter.")
        }

        print("Contract tests passed: \(passed)")
    }
}
