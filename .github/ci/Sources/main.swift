import Foundation

enum Command: String {
    case scope, changes, models, wire, gate, lint
    case toolchain, simulator, build, test, classify, verdict
    case key, labels, dump, current, baseline, compare
    case postgres, server, contract, verify, log
    case targets, protect, retarget

    func execute() throws {
        switch self {
        case .scope, .changes:
            try WorkflowEvent.current.detectChanges(server: self == .changes)
        case .models:
            try checkModels()
        case .wire:
            try checkWire()
        case .gate:
            let job = try required("GITHUB_JOB")

            guard let gate = Gate(rawValue: job) else {
                throw Failure("Unknown CI gate: \(job)")
            }

            try gate.verify(decode(required("RESULTS")), draft: env["DRAFT"] == "true")
        case .lint:
            try ci.lint()
        case .toolchain:
            try output("id", ci.toolchain)
        case .simulator:
            try ci.simulator()
        case .build, .test:
            try ios(test: self == .test)
        case .classify:
            try ci.classify()
        case .verdict:
            try Attempt.verify(decode(required("RESULTS")))
        case .key:
            try output("key", apiKey)
        case .labels:
            try ci.labels()
        case .dump:
            try DumpMode.dump.exportAPI()
        case .current:
            try DumpMode.current.exportAPI()
        case .baseline:
            try DumpMode.baseline.exportAPI()
        case .compare:
            try compareAPI()
        case .postgres:
            try ci.postgres()
        case .server:
            try ci.server()
        case .contract:
            try ci.contract()
        case .verify:
            try TestSummary.load("TestResults.xcresult").verifyContract()
        case .log:
            if files.fileExists(atPath: "scout-server/server.log") {
                print(try String(contentsOfFile: "scout-server/server.log", encoding: .utf8))
            }
        case .targets:
            try ci.targets()
        case .protect:
            try ci.protect()
        case .retarget:
            try ci.retarget()
        }
    }
}

do {
    let name = CommandLine.arguments.dropFirst().first ?? ""

    guard let command = Command(rawValue: name) else {
        throw Failure("Unknown CI command: \(name)")
    }

    try command.execute()
} catch {
    print("::error::\(error)")
    exit(1)
}
