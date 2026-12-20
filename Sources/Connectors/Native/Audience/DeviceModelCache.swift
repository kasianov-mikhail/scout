//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import ScoutDB

actor DeviceModelCache {
    private typealias Flight = Task<Void, any Error>

    private var models: [String: String] = [:]
    private var pending: [String: Flight] = [:]

    func models(for devices: Set<String>, fetch: @escaping @Sendable ([String]) async throws -> [EntityRecord]) async throws -> [String: String] {
        try Task.checkCancellation()
        var flights: Set<Flight> = []
        var missing: [String] = []

        for device in devices where models[device] == nil {
            if let flight = pending[device] {
                flights.insert(flight)
            } else {
                missing.append(device)
            }
        }

        if !missing.isEmpty {
            // A cancelled reader must not cancel a fetch shared with another range.
            let flight = Flight { [missing] in
                defer { clearPending(missing) }

                for record in try await fetch(missing) where record["device_id"] == record.uuid {
                    if let model: String = record["model"], !model.isEmpty {
                        models[record.uuid] = model
                    }
                }
            }

            for device in missing {
                pending[device] = flight
            }
            flights.insert(flight)
        }

        for flight in flights {
            let result = await flight.result
            try Task.checkCancellation()
            try result.get()
        }

        return devices.reduce(into: [:]) { result, device in
            result[device] = models[device]
        }
    }

    private func clearPending(_ devices: [String]) {
        for device in devices {
            pending[device] = nil
        }
    }
}
