import Foundation

struct Runtimes: Decodable {
    struct Runtime: Decodable {
        struct Device: Decodable {
            let name: String
        }

        let platform: String?
        let isAvailable: Bool
        let version: String
        let supportedDeviceTypes: [Device]?
        let identifier: String
    }

    let runtimes: [Runtime]

    func identifier(ios: String, device: String) -> String? {
        runtimes.last {
            $0.platform == "iOS" && $0.isAvailable && $0.version.hasPrefix(ios + ".")
                && $0.supportedDeviceTypes?.contains(where: { $0.name == device }) == true
        }?.identifier
    }
}

func simulator() throws {
    struct Devices: Decodable {
        struct Device: Decodable {
            let name: String
            let udid: String
        }

        let devices: [String: [Device]]
    }

    let ios = try required("IOS")
    let device = try required("DEVICE")

    var selectedRuntime: String? {
        get throws {
            let list: Runtimes = try decode(read("xcrun", ["simctl", "list", "runtimes", "--json"]))

            return list.identifier(ios: ios, device: device)
        }
    }

    var runtime = try selectedRuntime

    if runtime == nil {
        var arguments = ["-downloadPlatform", "iOS"]

        if let version = env["RUNTIME"], !version.isEmpty {
            arguments += ["-buildVersion", version]
        }

        let log = try required("RUNNER_TEMP") + "/ios-runtime-download.log"

        do {
            try loggedBuild(arguments, log: log)
        } catch {
            guard try String(contentsOfFile: log, encoding: .utf8).contains("NSURLErrorDomain Code=-1005") else {
                throw error
            }

            sleep(5)
            try run("xcodebuild", arguments)
        }

        runtime = try selectedRuntime
    }

    guard let runtime else {
        try run("xcrun", ["simctl", "list", "runtimes"])

        throw Failure("No available iOS \(ios) simulator runtime supports \(device).")
    }

    let list: Devices = try decode(read("xcrun", ["simctl", "list", "devices", "available", "--json"]))
    let existing = list.devices[runtime]?.first { $0.name == device }

    let udid = try existing?.udid ?? read("xcrun", ["simctl", "create", device, device, runtime])

    try output("udid", udid)
}
