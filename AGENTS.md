# Scout conventions

## Working across Scout repositories

When a task involves `scout-db`, `scout-demo`, `scout-ip`, or `scout-server`, read the root `AGENTS.md` of each repository before working in it. For the files in scope, also check for `AGENTS.md` files along the path from the repository root to those files. Apply each repository's instructions when working in that repository.

## Design references

- Before editing Scout UI in Figma or in code, search the entire Scout design file for precedents. Search first by purpose, then by visual form. For example, check how Scout presents an hourly series before looking for a similar column chart.
- At the start of each Scout UI task, load the current outline of every page in the Scout Figma file through MCP. Include screen and component names and relevant section labels, including pages outside the area being edited. Search that live context across the entire file.
- Open the closest existing references and check their live frames or renders before editing. Reuse the relevant Scout patterns for labels, units, states, alignment, spacing, and interaction. Follow any explicit design decision the user gives for the current task.

## UI strings

- Scout UI strings must always render in source English: use `Text(verbatim: …)` for literals (or `.navigationTitle(en: …)` for titles) so they don't resolve through the host app's `LocalizedStringKey` catalog.

## Dynamic Type

- All Scout UI renders at a fixed text size and does not support Dynamic Type. `HomeView` pins it with `.dynamicTypeSize(.large)` at the root. The single public entry point `scoutHome(isPresented:backends:)` presents `HomeView`.
- Keep this cap. A new public view or entry point that does not go through `HomeView` gets the same cap.
- Do not propose Dynamic Type support or removing the cap in plans, reviews, or audits.
- A mockup, task prompt, or spec that asks for `minHeight` or Dynamic Type still gets fixed heights: list rows use `frame(height:)` from `CGFloat+ListRows`, and long text truncates instead of wrapping.

## Sections and lists

- Use `Section` from ScoutUI for screen sections. Let it own the insets. Set `rowEdges` when fixed-height rows touch the top or bottom of the content. Follow the Scout section guide at `~/.codex/private/scout/design/components/section-header.md` for spacing, states and component usage.
- Place `Header` inside the `Section` header closure. Add `Separator()` below it when needed. Keep separators outside the fixed heights of headers and rows.
- Use only `.listStyle(.plain)` for `List`s. Keep native list section headers and footers empty. Apply `.listRowSeparator(.hidden)` to non-row content.

## Typography

- Use flat `Font` constants in `Primitives/Styles/Tokens/Font+Styles.swift`. Prefix style names by family (`sansRow`, `monoValue`, `roundedNumberXL`). Match the text’s role to the Scout type scale in `~/.codex/private/scout/design/patterns/tokens.md`. Reuse existing styles across loaded and placeholder states.
- Use 11 pt for axes, legends, field labels and secondary version metadata. Use 13 pt for timeline timestamps, metric names, stack frames, measured values and release row statuses. Large rounded readouts go up to 34 pt. Keep 10, 12 and 40 pt out of text styles. Icon sizes and spacing are independent.
- Check the first and last axis labels and narrow columns at the rendered font size. Keep fixed list row heights and match the loading and loaded layouts.

## Colour tokens

- Use shared `Color` tokens from `Primitives/Styles/Colors/Color+Tokens.swift` directly. Avoid local aliases that only give an existing token another name.
- Choose the token by its role, even when values match. For example, use `textLink` for link text and `fillAccent` for an accent fill.

## Text colour and weight

- Mockups are drawn for print, and glyph strokes thin enough to fade at antialiasing render lighter on device than in the design file, while solid fills do not shift at all. The code compensates for that; the mockups keep their original values on purpose.
- The three grey text tokens sit darker than the mockup: `text-muted` `#7C7C80` against `#8E8E93` (measured on device), `text-secondary` `#5E5E62` against `#6C6C70`, and `text-disabled` `#AEAEB2` against `#C7C7CC` — the last two recomputed with the same factor of 0.87 per channel. The compensation is light-mode only; the dark values are not in the design and keep the closest system colour.
- Every other token takes the design's own value: colored text (`text-danger`, `text-warning`, `text-success`, `text-link`, …), fills, lines, and chart columns do not shift.
- Regular text is 450, not 400, and monospaced and rounded styles carry the same weight. Every body style goes through `Font.book`; a new text style uses `Font.book` and never `Font.system(size:weight:.regular)`.
- Weights 600 and 700 keep `.semibold` and `.bold`. Do not move them to 650 or 750.
- A mockup, spec, or review that hands over `#8E8E93`, `#6C6C70`, `#C7C7CC`, or weight 400 for body text gets these code values, not the mockup ones.

## UI verification

- After a UI change, compare the rendered screen with the reference at the same size before reporting it done. Use a simulator screenshot, an Xcode preview, or a screenshot from the user.
- For a visual fix, include the screenshot in the final report, or name the visual points that remain unverified.
- Do not report a visual change as done from reading the code alone.

## Loading ink

- A screen that crossfades from a skeleton to loaded content and shows colored content (badges, method labels, status reasons, timeline markers) applies `.loadingInk(isLoading:)` at its root, next to the crossfade animation: the content is gray while loading and inks in 200 ms after, matching the designs' `.tl` → `.ink` transition.
- Check every screen the change touches, not only the new one, and add the missing call where such a screen has none.

## Initializer assignments

- In an initializer, if at least one property assignment needs `self.` (a parameter or local shadows the property), prefix every property assignment with `self.` for consistency; if none needs it, omit `self.` from all of them.

## Provider naming

- A view with a single `@StateObject` provider names it `provider` (e.g. `@StateObject var provider = StatProvider(eventName: "Session")`), regardless of the concrete provider type.
- A view with more than one `@StateObject` provider gives each a descriptive name reflecting what it represents (e.g. `activities`, `sessions`, `crashes`, `releases`, `logs`).

## Sample data

- A single instance is `sample` (`static var`, or `static func sample(...)` when parameterized); a collection is `samples` (`static var`/`let [Type]`) — both built directly via the initializer.
- Types with `samples` conform to `Fixture` (`Sources/Scout/UI/Database/Fixture.swift`), whose single generic bridge supplies `[Type].samples` and bare `.samples` for every conformer — independent of `RecordDecodable`.
- A type with more than one sample helper groups them in one `extension Type: Fixture { ... }` in `Type+Fixture.swift` next to the type's main file (e.g. `Device+Fixture.swift`); a type with only `samples` keeps it in the main file.
- Providers/view models don't expose `fixture()`. A `#Preview` builds the provider directly and sets its published state inline, e.g. `provider.result = .success([ReleaseHealth].samples)`; if priming needs control flow, wrap it in a local `@MainActor func` (`#Preview`'s `@ViewBuilder` body rejects a bare loop) and call that in a `let`.
- Tests use `make<Name>(...)` instead.

## Core Data migrations

- Never reset, wipe, or destroy the persistent store to recover from a model mismatch — user data must survive schema changes.
- Every schema change ships as a new model version in `Scout.xcdatamodeld` (old versions are kept), relying on lightweight migration where the change is inferable; otherwise add a mapping model (`.xcmappingmodel`) and an `NSEntityMigrationPolicy` if needed.
- Core Data cannot migrate a store down to an older model, so prefer additive, backward-compatible changes (new optional attributes, new entities) when feasible — that is the only practical form of a reverse migration.

## Server contract

- scout and scout-server (`kasianov-mikhail/scout-server`) share an HTTP wire-format contract, so changes to the two repos are often interrelated: a change to request/response shapes, field names, the queryable-field set, or endpoints on the scout side (the `Core/Database/Backend` layer — `HTTPQueryCoding`, `HTTPRecordCoding`, `HTTPDatabase`) usually needs a matching change in scout-server, and vice versa.
- They are separate repos, so a contract change normally ships as a PR in each — link the matching PR in the other repo from both descriptions.
- `ServerContractTests` (run by the `Server` workflow in `.github/workflows/server.yml`, which boots a real scout-server) guards the wire format, so extend and run it when you touch either side rather than assuming the contract still holds.

## Aggregated reads

- Dashboard charts, readouts, counts and search indexes read pre-aggregated data, never a page-by-page scan of raw records over a date range.
  - Native: declare a scout-db aggregate in the catalog (`CatalogEntry+Entries.swift`) and read it with `store.query(...).series(...)`.
  - Hosted: compute it on the server behind `GET /metrics/series` or a dedicated endpoint (a contract change — see "Server contract"). Don't reintroduce grid/matrix records.
- Don't add a new `store.records(...)` or `datedIDs(...)` (Native) or `readAll(...)` (ScoutUI) over a date range to build an aggregate on the client. Raw reads are fine only when something else bounds them: one device, session or install, one page of a paginated feed, or one incident's detail.
- Never widen a raw scan to `.distantPast` or the whole history; such reads grow every day the app is live.
- An aggregate added to an already published entity starts at the next hour (`since`); scout-db folds older records with `RecordFold`, so no backfill is needed. A derived key (`derive:`) is absent on records written before it existed — handle the empty group.
- A catalog change republishes the CloudKit schema; clients on other SDK versions compare it for equality (`CatalogEntry+Publish.swift`), so check that the change is additive.
- If an aggregate needs a new scout-db feature, ask before changing scout-db or creating a scout-db tag.
- In a plan or review, flag any read whose cost grows with the number of events, sessions or installs, and estimate it at a realistic audience (e.g. 1k DAU, 400 records per CloudKit page).

## Release names

- A GitHub release title is `X.Y.Z — Theme`. The theme names the headline change in 12 characters or fewer, so the release sidebar does not truncate it.
- The theme is a noun or a short noun phrase: no "and", no verbs, no lists. Every other change goes to the release notes.
- A breaking change does not go into the title. Mark it with **Breaking:** in the release notes.

```
✗ 0.4.0 — MetricKit diagnostics and on-device symbolication
✓ 0.4.0 — MetricKit
```

## Worktrees

- Create every worktree at `.agents/worktrees/<name>` in the main worktree.
- Do not use `.claude`: the repository dropped it in favor of `.agents`, and only `.agents` is ignored.
