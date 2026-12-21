//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout

@MainActor
final class MetricsListProvider: ObservableObject, SeriesProvider {
    typealias Output = [MetricTile]

    @Published var range: MetricRange {
        didSet {
            if oldValue != range {
                cancelRefresh()
            }
        }
    }

    private struct Snapshot {
        let day: Date
        let result: ProviderResult<Output>
        var refreshError: Error?
    }

    @Published private var snapshots: [MetricRange: Snapshot] = [:]

    private var refresh: Task<Void, Never>?
    private var refreshDay: Date?
    private var waiters: [UUID: CheckedContinuation<ProviderResult<Output>, Never>] = [:]
    private let now: () -> Date

    init(_ result: ProviderResult<Output>? = nil, range: MetricRange = .today, now: @escaping () -> Date = Date.init) {
        self.range = range
        self.now = now
        self.result = result
    }

    private var snapshot: Snapshot? {
        guard let snapshot = snapshots[range], snapshot.day == now().startOfDay else {
            return nil
        }
        return snapshot
    }

    var result: ProviderResult<Output>? {
        get {
            snapshot?.result
        }
        set {
            if case .failure(let error) = newValue, case .success = result {
                snapshots[range]?.refreshError = error
            } else {
                snapshots[range] = newValue.map { Snapshot(day: refreshDay ?? now().startOfDay, result: $0) }
            }
        }
    }

    var tiles: Output? { try? result?.get() }
    var refreshError: Error? { snapshot?.refreshError }

    func fetch(in database: SeriesReader) async throws -> Output {
        try Task.checkCancellation()

        let request = MetricTileRequest(database: database, timestamp: now(), range: range)
        let day = request.timestamp.startOfDay
        let id = UUID()

        let response = await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                if refreshDay != day {
                    cancelRefresh()
                    refreshDay = day
                }

                waiters[id] = continuation
                if refresh == nil {
                    refresh = Task { await update(request) }
                }
            }
        } onCancel: {
            Task { @MainActor in
                self.cancelWaiter(id)
            }
        }

        guard !Task.isCancelled, request.range == range, day == now().startOfDay else {
            throw CancellationError()
        }
        return try response.get()
    }

    private func cancelWaiter(_ id: UUID) {
        guard let waiter = waiters.removeValue(forKey: id) else {
            return
        }
        waiter.resume(returning: .failure(CancellationError()))
        if waiters.isEmpty {
            cancelRefresh()
        }
    }

    private func cancelRefresh() {
        refresh?.cancel()
        finish(.failure(CancellationError()))
    }

    private func finish(_ response: ProviderResult<Output>) {
        refresh = nil
        let pending = waiters.values
        waiters.removeAll()

        for waiter in pending {
            waiter.resume(returning: response)
        }
    }

    private func update(_ request: MetricTileRequest) async {
        let response: ProviderResult<MetricTileBuilder>
        do {
            try Task.checkCancellation()
            response = .success(try await request.execute())
        } catch {
            response = .failure(error)
        }

        if !Task.isCancelled {
            finish(response.map(\.tiles))
        }
    }
}
