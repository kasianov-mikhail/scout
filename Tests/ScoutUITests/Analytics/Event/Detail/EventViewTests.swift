//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import Scout
import Testing

@testable import ScoutUI

@MainActor
struct EventViewTests {
    @Test("Opening and reloading fetch only visible sections", arguments: [nil, 0, 2], [false, true])
    func visibleSections(paramCount: Int?, hasSession: Bool) async throws {
        let database = DatabaseStub()
        let sessionID = hasSession ? UUID() : nil
        var record = Event.stub(sessionID: sessionID).record
        record["param_count"] = paramCount
        record["params"] = Data(#"{"price":"5","currency":"USD"}"#.utf8)
        database.add(record)

        if let sessionID {
            database.add(.sessionStub(sessionID: sessionID, launchID: UUID(), installID: UUID(), startDate: Date()))
        }

        let event = try Event(record: record)
        let stat = StatProvider(subject: .event(event.name))
        let param = ParamProvider(recordID: event.id)
        let context = EventContextProvider(sessionID: sessionID ?? UUID(), deviceID: nil)
        let providers = EventView(event: event).providers(stat: stat, param: param, context: context)

        for attempt in 1...2 {
            await providers.fetchLatest(in: database)

            #expect(database.seriesReadCount == attempt)
            #expect(database.lookupCount(for: event.id) == (paramCount == 2 ? attempt : 0))
            if paramCount == 2 {
                #expect(try param.result?.get().map(\.key) == ["currency", "price"])
            } else {
                #expect(param.result == nil)
            }

            if let sessionID {
                #expect(database.lookupCount(for: sessionID.uuidString) == attempt)
                #expect(try context.result?.get().info.startDate != nil)
            } else {
                #expect(context.result == nil)
            }
        }
    }

    @Test("Retry loads parameters after a failed lookup")
    func retry() async throws {
        let database = DatabaseStub()
        var record = Event.stub().record
        record["param_count"] = 1
        let event = try Event(record: record)
        let param = ParamProvider(recordID: event.id)

        await param.fetchLatest(in: database)
        #expect(param.error != nil)
        #expect(database.lookupCount(for: event.id) == 1)

        record["params"] = Data(#"{"price":"5"}"#.utf8)
        database.add(record)
        await param.fetchAgain(in: database)

        #expect(try param.result?.get().first?.value == "5")
        #expect(database.lookupCount(for: event.id) == 2)
    }
}
