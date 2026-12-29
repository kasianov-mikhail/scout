import Foundation

func kernelEvent(_ line: String) -> String? {
    let paths = ["ScoutTests", "ScoutModel.sqlite", "Seed.sqlite", "scout-sqlite/trace-pulse"]
    let operations = ["mkdir", "rmdir", "unlink", "rename", "removefile"]

    return paths.contains(where: line.contains) && operations.contains(where: line.contains) ? line : nil
}

private func paths(in value: Any) -> [String] {
    if let array = value as? [Any] {
        return array.flatMap(paths)
    }

    guard let object = value as? Object else {
        return []
    }

    let path = object["path"] as? String

    return [path].compactMap { $0 } + object.values.flatMap(paths)
}

func endpointEvent(_ line: String) -> String? {
    guard let message = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? Object else {
        return nil
    }

    guard let event = message["event"] as? Object, let operation = event.keys.first else {
        return nil
    }

    let files = paths(in: event)
    let relevant = files.contains {
        $0.contains("/ScoutTests/") || $0.hasSuffix("/ScoutTests")
            || $0.hasSuffix("/data/Library/Application Support") || $0.hasSuffix("/scout-sqlite/trace-pulse")
    }

    guard relevant else {
        return nil
    }

    let process = message["process"] as? Object
    var record: Object = ["operation": operation, "paths": files]
    record["time"] = message["time"]
    record["executable"] = (process?["executable"] as? Object)?["path"]
    record["pid"] = (process?["audit_token"] as? Object)?["pid"]

    return (try? JSONSerialization.data(withJSONObject: record)).map { String(decoding: $0, as: UTF8.self) }
}

extension FileHandle {
    func collectLines(to path: String, filter: (String) -> String?) {
        var buffer = Data()

        while true {
            let chunk = availableData

            if chunk.isEmpty {
                break
            }

            buffer.append(chunk)

            while let newline = buffer.firstIndex(of: 10) {
                let line = String(decoding: buffer[..<newline], as: UTF8.self)

                if let event = filter(line) {
                    try? append(event, to: path)
                }

                buffer.removeSubrange(...newline)
            }
        }
    }
}
