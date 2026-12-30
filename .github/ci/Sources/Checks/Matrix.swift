import Foundation

struct Matrix: Codable {
    struct Leg: Codable {
        let ios: Int
        let os: String
        let device: String
        let runtime: String?
        let preview: Bool?
        let minutes: Int?
    }

    let configuration: [String]
    let ios: [Int]
    let include: [Leg]

    static var configured: [Leg] {
        get throws {
            try decode(String(contentsOfFile: ".github/matrix/ios.json", encoding: .utf8))
        }
    }
}

extension Matrix {
    init(for event: WorkflowEvent, legs: [Leg]) throws {
        let versions = try event.versions(in: legs)
        configuration = [event.configuration]
        ios = versions
        include = legs.filter { versions.contains($0.ios) }
    }
}
