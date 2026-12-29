import Foundation

// Diagnostics are best effort. A denied eslogger must not stop fs_usage or the tests.
final class Trace {
    private let directory: String
    private let stopped = DispatchGroup()
    private let workers = DispatchGroup()
    private let endpoint = Process("sudo", ["-n", "/usr/bin/eslogger", "unlink", "rename"])

    init(temp: String, device: String) {
        directory = temp + "/scout-sqlite/"

        stopped.enter()

        do {
            try files.createDirectory(atPath: directory, withIntermediateDirectories: true)
            try start(endpoint, name: "endpoint", output: "endpoint.jsonl", filter: endpointEvent)
        } catch {
            print("Endpoint trace unavailable: \(error)")
        }

        DispatchQueue.global().async(group: workers) { self.kernel() }
        DispatchQueue.global().async(group: workers) { self.monitor(device) }
    }

    private func start(_ process: Process, name: String, output: String, filter: @escaping (String) -> String?) throws {
        let path = directory + output
        let errors = directory + name + "-errors.log"

        for file in [path, errors] where !files.fileExists(atPath: file) {
            try Data().write(to: URL(fileURLWithPath: file))
        }

        let log = try FileHandle(forWritingTo: URL(fileURLWithPath: errors))
        try log.seekToEnd()
        process.standardError = log

        let pipe = Pipe()
        process.standardOutput = pipe
        try process.run()

        DispatchQueue.global().async(group: workers) {
            pipe.fileHandleForReading.collectLines(to: path, filter: filter)
        }
    }

    private func kernel() {
        while stopped.wait(timeout: .now()) == .timedOut {
            let process = Process("sudo", ["-n", "/usr/bin/fs_usage", "-w", "-f", "filesys", "-t", "10"])

            do {
                try start(process, name: "kernel", output: "kernel.log", filter: kernelEvent)
                process.waitUntilExit()
            } catch {
                return print("Kernel trace unavailable: \(error)")
            }

            sleep(1)
        }
    }

    private func monitor(_ device: String) {
        let root =
            files.homeDirectoryForCurrentUser.path + "/Library/Developer/CoreSimulator/Devices/\(device)"
            + "/data/Library/Application Support/ScoutTests"

        let path = directory + "directory.log"
        try? "destination=\(device)\npath=\(root)\n".write(toFile: path, atomically: true, encoding: .utf8)

        var previous = "unknown"
        var nextPulse = Date.distantPast

        repeat {
            if Date() >= nextPulse {
                nextPulse = Date().addingTimeInterval(15)
                let pulse = directory + "trace-pulse"
                try? Data().write(to: URL(fileURLWithPath: pulse))
                try? files.removeItem(atPath: pulse)
            }

            let inode = (try? files.attributesOfItem(atPath: root)[.systemFileNumber] as? NSNumber)?.stringValue

            if previous != (inode ?? "absent") {
                previous = inode ?? "absent"
                try? append("\(Date().ISO8601Format()) inode=\(previous)", to: path)
            }
        } while stopped.wait(timeout: .now() + 1) == .timedOut
    }

    func stop() {
        stopped.leave()

        if endpoint.isRunning {
            endpoint.terminate()
        }

        _ = workers.wait(timeout: .now() + 13)
    }
}
