import Foundation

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
