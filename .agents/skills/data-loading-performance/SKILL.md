---
name: data-loading-performance
description: "Find and reduce the time users wait for Scout dashboard data on CloudKit. Use when investigating slow loads, auditing data access, or adding, changing or reviewing a screen's loading path through ScoutUI providers, caches, Native queries or scout-db aggregates. Compare time saved at 1k, 10k and 100k DAU."
---

Optimize the time from a user action to a useful, correct result. Preserve the requested range, filters, ordering, accuracy and freshness. Get agreement before changing semantics, such as replacing an exact total with “N+”.

## Trace the wait

- Start at the screen open, refresh, search or next page. Identify the first content the user can act on and what must finish before it appears. Track time to complete data separately when sections load independently.
- Follow the provider through the cache and connector to the actual database operations. Include loops hidden in helpers, cursor continuations, retries, decoding, sorting and work on the main actor. Check cold opens and repeat visits separately.
- For a project audit, inventory entry points and shared readers first. Follow the Native path to CloudKit. Group callers with the same cause. Identify unexamined paths. When changing shared code, check for regressions in other callers.
- Add sequential waits. For parallel branches that must all finish, use the longest branch including contention for shared limits. Recompute the whole path after each proposed change. Two parallel reads taking 8 s and 6 s finish in 8 s. Cutting the second to 1 s saves no screen time unless it can render independently.

## Find the cheapest effective change

| Signal | What to check |
|---|---|
| A screen waits for unused data | Map each displayed value to the fields and dates it consumes. Remove unused reads and narrow oversized ranges. Preserve any lookback needed for rolling windows and any data reused by a destination. |
| All pages loaded for a number | Trace the result to its consumers, including deferred `async let` values. Check `readAll`, cursor loops, `fetchAll`, `.count`, reductions and grouping even for a single session or device. Look for an existing aggregate or an already loaded result. |
| A list waits for its entire history | Fetch the first page with the correct filter and order. Defer subsequent pages. A page cannot establish a global ranking or exact total. |
| Identical work across sections or inputs | Compare actual backend requests. Share equivalent in-flight work, reuse fetched data or cancel obsolete loads. Keep backend, filters and range in the identity. |
| A lookup per ID or serial independent requests | Deduplicate and batch supported lookups. Overlap independent work within backend limits. Preserve ordering, missing results and error handling. |
| Repeat visits fetch the same history | Check cache scope, keys, coverage and invalidation. Reuse frozen spans and fetch the mutable tail. Check late writes and gaps between chunks. |
| Large responses or slow local processing | Project needed fields, defer heavy payloads and measure decoding, peak live records and main-thread work. Moving work off the first screen can still slow the next interaction. |

A bounded detail read can still span many pages. Compare typical and heavy cases using records per session, device or incident. Avoid an extra aggregate when the same records are already required and available in full. Keep raw reads within Scout's allowed bounds. Dashboard totals, charts and search indexes over a range must use an aggregated source even for small audiences.

## Check Native and scout-db

Inspect the resolved scout-db implementation and the entity's catalog declaration. Match the grouping, time field, filter and measure. Reuse a covering aggregate first.

- For a time range use `store.query(...).series(metric: .sum, group: ..., range: ...)` over a declared count and sum the relevant points for a total. Check hour boundaries. For a covered full-history query consider `.count()` or grouped `.totals(...)`. Neither takes a date range. An unsupported filter can throw. A count by event name cannot answer a count by session ID.
- Count actual weeks intersecting the range and present in the head. An explicit group can skip index pages. Otherwise count index parts per active week. Count requested vector IDs across groups, weeks and shards, including misses. A key per device can still grow with the audience. Distinguish records, request batches and concurrent waves.
- On a published entity, check `since`. For earlier dates `RecordFold` can read raw records across all groups before filtering, concurrently with vector reads. An unbounded count can repeat this indefinitely. Check missing derived keys on old records. Compare transition and steady state separately.
- Before adding an aggregate, check readers, writes per batch, shared keys, cache hits, conflicts and index updates. Preserve published schema compatibility. Check the actual schema before assuming removal saves writes.

## Compare and verify

In plans and reviews, flag reads that scale with events, sessions or installs and estimate their cost. State the target audience and put it first in comparisons. Rank fixes by seconds saved until useful content at the target audience. Use frequency, implementation cost and write impact to break close ties. Flag regressions. For plans, reviews and results, show the affected paths and assumptions concisely.

| Screen and action · cache state | Target DAU | Second workload | Third workload | Evidence and limiting factor |
|---|---|---|---|---|
| Each affected path | before → after (s) | before → after (s) | before → after (s) | measured or estimated, seconds saved at target |

- Use workload data when available. Otherwise model 2 sessions per daily active device, 30 events per session and WAU ≈ 2.5 × DAU. Vary skew, group counts and range independently. Keep per-session work fixed across tiers unless evidence links it to DAU.
- Check the requested page size and cursor behavior. Scout defaults to 400 records. A full final page can require another read to detect the end, and one app page can span several CloudKit requests. Use observed latency or justify the estimate for each operation. Show the batches, latency and dependencies behind estimates. Where timing lacks a basis, report work counts or bounds and name the missing measurement. Avoid universal timeout or throttling thresholds.
- Measure elapsed time at the user-visible boundary under comparable conditions. Report call counts separately. For changed reads, test the result and backend calls with a counting database, including multiple pages and empty data. For covered Native aggregates verify zero raw queries after schema setup. Exercise the transition separately.
- Report remaining bottlenecks, uncertainty and what was actually tested. A faster individual query only earns the seconds it removes from the user's wait.
