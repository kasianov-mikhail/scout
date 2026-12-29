import Foundation

func execute(_ command: String) throws {
    switch command {
    case "scope", "changes":
        try detectChanges(server: command == "changes")
    case "models":
        try checkModels()
    case "wire":
        try checkWire()
    case "gate":
        try gate(required("GITHUB_JOB"), decode(required("RESULTS")), draft: env["DRAFT"] == "true")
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
    case "verdict":
        try verifyAttempts(decode(required("RESULTS")))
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
