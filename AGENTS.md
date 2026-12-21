# Scout conventions

## Sample data

- A single instance is `sample` (`static var`, or `static func sample(...)` when parameterized); a collection is `samples` (`static var`/`let [Type]`) — both built directly via the initializer.
- Types with `samples` conform to `Fixture` (`Sources/ScoutUI/Support/Utilities/Formatting/Fixture.swift`), whose single generic bridge supplies `[Type].samples` and bare `.samples` for every conformer — independent of `RecordDecodable`.
- A type with more than one sample helper groups them in one `extension Type: Fixture { ... }` in `Type+Fixture.swift` next to the type's main file (e.g. `Device+Fixture.swift`); a type with only `samples` keeps it in the main file.
- Providers/view models don't expose `fixture()`. A `#Preview` builds the provider directly and sets its published state inline, e.g. `provider.result = .success([ReleaseHealth].samples)`; if priming needs control flow, wrap it in a local `@MainActor func` (`#Preview`'s `@ViewBuilder` body rejects a bare loop) and call that in a `let`.
- Tests use `make<Name>(...)` instead.

## Core Data migrations

- Never reset, wipe, or destroy the persistent store to recover from a model mismatch — user data must survive schema changes.
- Every schema change ships as a new model version in `Scout.xcdatamodeld` (old versions are kept), relying on lightweight migration where the change is inferable; otherwise add a mapping model (`.xcmappingmodel`) and an `NSEntityMigrationPolicy` if needed.
- Core Data cannot migrate a store down to an older model, so prefer additive, backward-compatible changes (new optional attributes, new entities) when feasible — that is the only practical form of a reverse migration.

## Server contract

- scout and scout-server (`kasianov-mikhail/scout-server`) share an HTTP wire-format contract, so changes to the two repos are often interrelated: a change to request/response shapes, field names, the queryable-field set, or endpoints on the scout side (the `Sources/Connectors/Hosted` layer — `HTTPQueryCoding`, `HTTPRecordCoding`, `HTTPDatabase`) usually needs a matching change in scout-server, and vice versa.
- They are separate repos, so a contract change normally ships as a PR in each — link the matching PR in the other repo from both descriptions.
- `ServerContractTests` (run by the `Server` workflow in `.github/workflows/server.yml`, which boots a real scout-server) guards the wire format, so extend and run it when you touch either side rather than assuming the contract still holds.

## Aggregated reads

- Dashboard charts, readouts, counts and search indexes read pre-aggregated data, never a page-by-page scan of raw records over a date range.
  - Native: declare a scout-db aggregate on the relevant entity in `Sources/Connectors/Native/Catalog` and read it with `store.query(...).series(...)`.
  - Hosted: compute it on the server behind `GET /api/v1/metrics/series` or a dedicated endpoint (a contract change — see "Server contract"). Don't reintroduce grid/matrix records.
- Don't add a new `store.records(...)` or `datedIDs(...)` (Native) or `readAll(...)` (ScoutUI) over a date range to build an aggregate on the client. Raw reads are fine only when something else bounds them: one device, session or install, one page of a paginated feed, or one incident's detail.
- Never widen a raw scan to `.distantPast` or the whole history; such reads grow every day the app is live.
- An aggregate added to an already published entity starts at the next hour (`since`); scout-db folds older records with `RecordFold`, so no backfill is needed. A derived key (`derive:`) is absent on records written before it existed — handle the empty group.
- A catalog change republishes the CloudKit schema; clients on other SDK versions compare it for equality (`CatalogEntry+Publish.swift`), so check that the change is additive.
