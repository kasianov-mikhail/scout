import Foundation

func execute(_ command: String) throws {
    switch command {
    case "scope", "changes":
        try detectChanges(server: command == "changes")
    case "models":
        try checkModels()
    case "wire":
        try checkWire()
    case "tests-gate", "api-gate", "contract-gate":
        try gate(command, decode(required("RESULTS")), draft: env["DRAFT"] == "true")
    case "lint":
        try lint()
    case "toolchain":
        try output("id", toolchain)
    case "simulator":
        try simulator()
    case "build", "test":
        try ios(test: command == "test")
    case "classify":
        try classify()
    case "report-test":
        throw Failure("A test failed. Fix the test or the code behind it.")
    case "report-build":
        throw Failure("The build failed.")
    case "report-infrastructure":
        throw Failure("The runner stopped without a build or test failure.")
    case "key":
        try output("key", apiKey)
    case "labels":
        try labels()
    case "dump", "current", "baseline":
        try dumpAPI(command)
    case "compare":
        try compareAPI()
    case "postgres":
        try postgres()
    case "server":
        try server()
    case "contract":
        try contract()
    case "verify":
        try verify()
    case "log":
        if files.fileExists(atPath: "scout-server/server.log") {
            print(try String(contentsOfFile: "scout-server/server.log", encoding: .utf8))
        }
    case "retry":
        try retry()
    case "targets":
        try targets()
    case "protect":
        try protect()
    case "retarget":
        try retarget()
    default:
        throw Failure("Unknown CI command: \(command)")
    }
}

do {
    try execute(CommandLine.arguments.dropFirst().first ?? "")
} catch {
    print("::error::\(error)")
    exit(1)
}
