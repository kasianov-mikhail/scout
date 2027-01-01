//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.
//

import Scout
import SwiftUI

@MainActor
final class IncidentBreakdownProvider: ObservableObject, RecordProvider {
    @Published var result: ProviderResult<IncidentBreakdown>?

    var value: IncidentBreakdown? {
        if case .success(let value) = result {
            return value
        }
        return nil
    }

    private var deviceIDs: [UUID]
    private var sessionIDs: [UUID]
    private var modelsByDevice = ResolvedLabels()
    private var versionsBySession = ResolvedLabels()
    private var appVersionsBySession = ResolvedLabels()

    init(_ result: ProviderResult<Output>? = nil, deviceIDs: [UUID], sessionIDs: [UUID]) {
        self.deviceIDs = deviceIDs
        self.sessionIDs = sessionIDs
        self.result = result
    }

    func fetch(deviceIDs: [UUID], sessionIDs: [UUID], in database: DatabaseReader) async {
        let unchanged = Set(deviceIDs) == Set(self.deviceIDs) && Set(sessionIDs) == Set(self.sessionIDs)

        guard result == nil || !unchanged else {
            return
        }

        self.deviceIDs = deviceIDs
        self.sessionIDs = sessionIDs
        await fetchLatest(in: database)
    }

    func fetch(in database: RecordReader) async throws -> IncidentBreakdown {
        let missingDevices = modelsByDevice.missing(ids: deviceIDs)
        let missingSessions = Array(
            Set(versionsBySession.missing(ids: sessionIDs))
                .union(appVersionsBySession.missing(ids: sessionIDs))
        )

        async let models = IncidentLabelLookup<Device>(database: database, idField: "device_id")
            .labels(ids: missingDevices, fields: ["model"])
        async let sessions = IncidentLabelLookup<Session>(database: database, idField: "session_id")
            .labels(ids: missingSessions, fields: ["os_version", "app_version"])

        let (foundModels, foundSessions) = try await (models, sessions)

        modelsByDevice.merge(found: foundModels["model"] ?? ResolvedLabels())
        versionsBySession.merge(found: foundSessions["os_version"] ?? ResolvedLabels())
        appVersionsBySession.merge(found: foundSessions["app_version"] ?? ResolvedLabels())

        let deviceModels = modelsByDevice.labels(ids: deviceIDs)
        let sessionVersions = versionsBySession.labels(ids: sessionIDs)
        let sessionAppVersions = appVersionsBySession.labels(ids: sessionIDs)

        return IncidentBreakdown(
            devices: IncidentBreakdown.segments(from: Array(deviceModels.values)),
            osVersions: IncidentBreakdown.segments(from: Array(sessionVersions.values)),
            appVersions: IncidentBreakdown.segments(from: Array(sessionAppVersions.values)),
            modelsByDevice: deviceModels,
            appVersionsBySession: sessionAppVersions
        )
    }
}
