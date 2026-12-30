import Foundation

enum CheckStatus: String, Decodable {
    case success, failure, skipped, cancelled, abandoned, unknown

    init(from decoder: Decoder) throws {
        let value = try decoder.singleValueContainer().decode(String.self)
        self = CheckStatus(rawValue: value) ?? .unknown
    }
}

struct Check: Decodable {
    let result: CheckStatus
    let outputs: [String: String]?
}
