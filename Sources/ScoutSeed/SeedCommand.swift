//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Darwin
import DemoConnector
import Dispatch
import Foundation
import NativeConnector
import Scout

#if os(macOS)
    import Security
#endif

package enum SeedCommand {
    @MainActor package static func run(arguments: [String]) async throws {
        let end = Date().startOfHour
        let initial = SeedState(end: end)

        switch arguments {
        case ["--help"], ["-h"]:
            print("Usage: scout-seed [--dry-run | --catch-up-only]\nBuild the signed macOS app with scripts/build-scout-seed.sh for CloudKit writes.")
            return
        case ["--dry-run"]:
            initial.dryRun()
            return
        case [], ["--catch-up-only"]:
            break
        default:
            throw SeedError("Usage: scout-seed [--dry-run | --catch-up-only]")
        }

        #if os(macOS)
            try verifyEntitlements()
            let catchUpOnly = arguments == ["--catch-up-only"]
            let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("ScoutSeed/\(CloudSeedDestination.containerID)/Development")
            let journal = try SeedJournal(directory: directory)
            let saved = try journal.load()

            guard saved != nil || !catchUpOnly else {
                throw SeedError("Run the initial import before using --catch-up-only.")
            }

            let state = saved ?? initial
            guard state.scenario == DemoGenerator.version else {
                throw SeedError("Checkpoint uses scenario \(state.scenario); this executable generates scenario \(DemoGenerator.version).")
            }

            try state.validate()
            let cloud = try await CloudSeedDestination()
            try journal.save(state)
            let mayCreateMarker = state.layers.count == 1 && state.layers[0].through == state.origin && state.layers[0].slice == nil
            try await cloud.claim(owner: state.owner, allowCreation: mayCreateMarker)

            let progress = SeedProgress()
            progress.message("CloudKit Development | \(CloudSeedDestination.containerID)")
            progress.message("Checkpoint | \(directory.path)")

            let interrupt = SeedInterrupt {
                progress.message("Ctrl+C | Finishing the current CloudKit request.")
            }
            let catchUp = state.layers.map { $0.completed && $0.through < end ? $0.through : nil }

            var writer = SeedWriter(
                destination: cloud, journal: journal,
                pause: { delay in
                    let deadline = ContinuousClock.now + .seconds(max(0, delay))
                    while ContinuousClock.now < deadline, !interrupt.requested {
                        try await Task.sleep(for: min(.milliseconds(250), ContinuousClock.now.duration(to: deadline)))
                    }
                    return !interrupt.requested
                },
                onThrottle: { retryDelay, batchDelay in
                    progress.message("CloudKit rate limit | Checking the batch in \(Int(ceil(retryDelay))) s | Subsequent batches spaced by \(Int(batchDelay)) s.")
                },
                state: state)

            for (layer, progress) in state.layers.enumerated() {
                if let slice = progress.slice, slice.pending != nil {
                    do {
                        try await writer.verifyPending(slice.records(layer: layer + 1, startingAt: state.origin), layer: layer)
                    } catch {
                        throw SeedError("\(CloudSeedDestination.containerID) layer \(layer + 1), \(slice.start.seedLabel): \(error.localizedDescription)")
                    }
                }
            }

            while !interrupt.requested, let layer = writer.state.next(until: end, catchUpOnly: catchUpOnly), let slice = writer.state.layers[layer].slice {
                let records = slice.records(layer: layer + 1, startingAt: state.origin)
                let catchUpFrom = catchUp.indices.contains(layer) ? catchUp[layer] : nil

                progress.update(
                    state: writer.state,
                    layer: layer,
                    target: max(state.initialEnd, end),
                    catchUpFrom: catchUpFrom
                )

                do {
                    let finished = try await writer.writeSlice(
                        records,
                        layer: layer,
                        shouldStop: { interrupt.requested },
                        didWrite: progress.wrote
                    )
                    if !finished { break }
                } catch {
                    progress.message("Stopped | \(CloudSeedDestination.containerID) | layer \(layer + 1) | \(slice.start.seedLabel) to \(slice.end.seedLabel)")
                    if let current = writer.state.layers[layer].slice {
                        progress.message("Checkpoint | confirmed offset \(current.offset), pending \(current.pending ?? 0)")
                    }
                    throw error
                }
            }

            if let index = writer.state.layers.firstIndex(where: { $0.slice != nil }), let slice = writer.state.layers[index].slice {
                progress.message("Checkpoint saved | next: layer \(index + 1), \(slice.start.seedLabel), offset \(slice.offset)")
            } else if let last = writer.state.layers.last {
                progress.message("Checkpoint saved | layer \(writer.state.layers.count) through \(last.through.seedLabel)")
            }
        #else
            throw SeedError("CloudKit writes require macOS.")
        #endif
    }
}

#if os(macOS)
    extension SeedCommand {
        @MainActor fileprivate static func verifyEntitlements() throws {
            let error = SeedError("Build the app with scripts/build-scout-seed.sh using a development provisioning profile for \(CloudSeedDestination.containerID), then run its scout-seed executable.")

            guard let task = SecTaskCreateFromSelf(nil) else {
                throw error
            }
            guard let containers = SecTaskCopyValueForEntitlement(task, "com.apple.developer.icloud-container-identifiers" as CFString, nil) as? [String],
                containers.contains(CloudSeedDestination.containerID)
            else {
                throw error
            }
            guard let environment = SecTaskCopyValueForEntitlement(task, "com.apple.developer.icloud-container-environment" as CFString, nil) as? String,
                environment == "Development"
            else {
                throw error
            }
        }
    }

    @MainActor
    private final class SeedInterrupt {
        private let source: any DispatchSourceSignal
        private(set) var requested = false

        init(onInterrupt: @escaping @MainActor () -> Void) {
            signal(SIGINT, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: SIGINT, queue: .main)
            self.source = source
            source.setEventHandler { [weak self] in
                MainActor.assumeIsolated {
                    guard let self, !self.requested else { return }
                    self.requested = true
                    onInterrupt()
                }
            }
            source.resume()
        }
    }
#endif
