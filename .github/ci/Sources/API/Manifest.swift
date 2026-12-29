import Foundation

struct Manifest: Decodable {
    struct Platform: Decodable {
        let platformName: String
        let version: String
    }

    struct Product: Decodable {
        struct Kind: Decodable {
            let library: [String]?
        }

        let type: Kind
        let targets: [String]
    }

    let platforms: [Platform]
    let products: [Product]

    func arguments(derived: String) throws -> [String] {
        let productsPath = derived + "/Build/Products/Debug-iphonesimulator"
        let libraries = products.filter { $0.type.library != nil }

        let modules = Set(libraries.flatMap(\.targets)).sorted().filter {
            files.fileExists(atPath: "\(productsPath)/\($0).swiftmodule")
        }

        guard !modules.isEmpty, let ios = platforms.first(where: { $0.platformName == "ios" }) else {
            throw Failure("Missing library modules in \(productsPath) or iOS target in manifest")
        }

        let sdk = try read("xcrun", ["--sdk", "iphonesimulator", "--show-sdk-path"])
        var arguments = modules.flatMap { ["-module", $0] }
        arguments += [
            "-avoid-location", "-avoid-tool-args", "-sdk", sdk,
            "-target", "arm64-apple-ios\(ios.version)-simulator", "-I", productsPath,
        ]

        let maps = derived + "/Build/Intermediates.noindex/GeneratedModuleMaps-iphonesimulator"

        if files.fileExists(atPath: maps) {
            for map in try files.contentsOfDirectory(atPath: maps).sorted() where map.hasSuffix(".modulemap") {
                arguments += ["-Xcc", "-fmodule-map-file=\(maps)/\(map)"]
            }
        }

        return arguments
    }
}
