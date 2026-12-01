//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Darwin
import DemoConnector
import Foundation
import Scout

struct SeedState: Codable {
    let owner: UUID
    let scenario: Int
    let origin: Date
    let initialEnd: Date
    var layers: [Layer]

    struct Layer: Codable {
        var through: Date
        var completed = false
        var slice: Slice?
    }

    init(end: Date) {
        owner = UUID()
        scenario = DemoGenerator.version
        origin = end.addingYear(-1).startOfDay
        initialEnd = end
        layers = [.init(through: origin)]
    }

    func dryRun() {
        let records = DemoGenerator.records(in: origin..<initialEnd, layer: 1, startingAt: origin)
        print("Layer 1 | \(origin.seedLabel) to \(initialEnd.seedLabel)")
        for (type, group) in Dictionary(grouping: records, by: \.recordType).sorted(by: { $0.key < $1.key }) {
            print("\(type): \(group.count)")
        }
        print("Total: \(records.count)")
    }

    func validate() throws {
        guard origin == origin.startOfDay, origin < initialEnd, !layers.isEmpty else {
            throw SeedError("Invalid checkpoint history.")
        }
        for layer in layers {
            guard layer.through >= origin else {
                throw SeedError("Invalid checkpoint date.")
            }
            if let slice = layer.slice {
                guard slice.start == layer.through else {
                    throw SeedError("Invalid checkpoint slice.")
                }
                guard slice.start < slice.end, slice.end <= slice.target else {
                    throw SeedError("Invalid checkpoint slice.")
                }
                guard slice.offset >= 0, (slice.pending ?? 1) > 0 else {
                    throw SeedError("Invalid checkpoint slice.")
                }
            }
        }
    }

    mutating func next(until end: Date, catchUpOnly: Bool) -> Int? {
        let target = max(initialEnd, end)
        let index: Int
        if let existing = layers.firstIndex(where: { $0.through < target && ($0.completed || !catchUpOnly) }) {
            index = existing
        } else {
            guard !catchUpOnly else { return nil }
            index = layers.count
            layers.append(.init(through: origin))
        }
        let start = layers[index].through
        if layers[index].slice == nil {
            layers[index].slice = Slice(start: start, end: min(start.startOfDay.addingDay(), target), target: target)
        }
        return index
    }

    mutating func finishSlice(at index: Int) {
        guard let slice = layers[index].slice else { return }
        layers[index].through = slice.end
        layers[index].completed = layers[index].completed || slice.end == slice.target
        layers[index].slice = nil
    }
}

final class SeedJournal {
    private let file: URL
    private let lock: Int32

    init(directory: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let file = directory.appendingPathComponent("checkpoint.json")
        let lock = open(directory.appendingPathComponent("writer.lock").path, O_CREAT | O_RDWR, S_IRUSR | S_IWUSR)
        guard lock >= 0 else { throw SeedError("Cannot open the local writer lock at \(directory.path).") }
        guard flock(lock, LOCK_EX | LOCK_NB) == 0 else {
            close(lock)
            throw SeedError("Cannot acquire the writer lock at \(directory.path).")
        }
        self.file = file
        self.lock = lock
    }

    deinit { close(lock) }

    func load() throws -> SeedState? {
        let data: Data
        do {
            data = try Data(contentsOf: file)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return nil
        }
        return try JSONDecoder().decode(SeedState.self, from: data)
    }

    func save(_ state: SeedState) throws {
        try JSONEncoder().encode(state).write(to: file, options: .atomic)
    }
}

struct SeedError: LocalizedError {
    let errorDescription: String?

    init(_ message: String) {
        errorDescription = message
    }
}
