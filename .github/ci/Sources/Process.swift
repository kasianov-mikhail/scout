import Foundation

struct Failure: Error, CustomStringConvertible {
    let description: String

    init(_ message: String) {
        description = message
    }
}

let env = ProcessInfo.processInfo.environment
let files = FileManager.default

func required(_ key: String) throws -> String {
    guard let value = env[key], !value.isEmpty else {
        throw Failure("Missing \(key)")
    }

    return value
}

func append(_ text: String, to path: String) throws {
    let file = try FileHandle(forWritingTo: URL(fileURLWithPath: path))
    defer { try? file.close() }

    try file.seekToEnd()
    try file.write(contentsOf: Data((text + "\n").utf8))
}

func output(_ key: String, _ value: String) throws {
    print("\(key)=\(value)")
    try append("\(key)=\(value)", to: required("GITHUB_OUTPUT"))
}

func summary(_ text: String) throws {
    try append(text, to: required("GITHUB_STEP_SUMMARY"))
}

extension Process {
    convenience init(_ command: String, _ arguments: [String]) {
        self.init()
        executableURL = URL(fileURLWithPath: "/usr/bin/env")
        self.arguments = [command] + arguments
    }

    func check() throws {
        waitUntilExit()

        guard terminationStatus == 0 else {
            throw Failure("\(arguments?.first ?? "Process") exited with status \(terminationStatus)")
        }
    }
}

func run(_ command: String, _ arguments: [String]) throws {
    let process = Process(command, arguments)
    try process.run()
    try process.check()
}

func read(_ command: String, _ arguments: [String]) throws -> String {
    let process = Process(command, arguments)

    let pipe = Pipe()
    process.standardOutput = pipe
    try process.run()

    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    try process.check()

    return String(decoding: data, as: UTF8.self).trimmingCharacters(in: .newlines)
}

func decode<T: Decodable>(_ text: String) throws -> T {
    try JSONDecoder().decode(T.self, from: Data(text.utf8))
}

func json<T: Encodable>(_ value: T) throws -> String {
    try String(decoding: JSONEncoder().encode(value), as: UTF8.self)
}
