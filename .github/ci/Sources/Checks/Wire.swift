import Foundation

func checkWire() throws {
    let filter = try NSRegularExpression(pattern: required("PATTERN"))
    let symbols = Set(["HTTPDatabase", "HTTPQuery", "HTTPRecord", "RecordChunk", "RecordCursor"])
    var missing = symbols
    let declaration = try NSRegularExpression(pattern: #"(?:struct|enum|class) +(\w+)\b"#)
    let paths = try read("git", ["ls-files", "-z", "Sources"]).split(separator: "\0")

    for path in paths.map(String.init) where path.hasSuffix(".swift") {
        let source = try String(contentsOfFile: path, encoding: .utf8) as NSString
        let matches = declaration.matches(in: source as String, range: NSRange(location: 0, length: source.length))

        for match in matches {
            let name = source.substring(with: match.range(at: 1))

            if symbols.contains(name) {
                guard filter.matchesPath(path) else {
                    throw Failure("Server PATTERN misses \(path)")
                }

                missing.remove(name)
            }
        }
    }

    guard missing.isEmpty else {
        throw Failure("Missing wire declarations: \(missing.sorted())")
    }
}
