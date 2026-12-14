# Implementation tasks

## Local history and capture
- [x] Define a versioned historical-snapshot envelope with stable ID, capture instant, device-local calendar date/time-zone context, origin (automatic/manual), quote-refresh status, unavailable-quote exceptions, FX rate, and full portfolio snapshot.
- [ ] Implement a platform-aware local history store for Web and Android; verify atomic writes, capacity limits, corruption recovery, and migration behavior.
- [x] Implement daily automatic-capture eligibility using the device's local calendar date.
- [x] Gate automatic capture on a successful quote refresh for every position for which a quote is available; separately record positions with no quote or no trading.
- [x] If USD positions exist, require a valid updated USD/BRL rate before automatic capture; do not use stale FX values.
- [x] Retry a blocked daily capture after a later successful quote and FX refresh during the same local day; never create more than one automatic snapshot per local day.
- [x] Add manual capture without replacing or mutating existing records.
- [x] Add explicit-confirmation deletion; do not provide value editing.
- [x] Never automatically delete snapshots. Warn near local storage capacity; if a write fails, preserve existing records and report that the new snapshot was not saved.
- [x] Ensure portfolio imports, transaction edits, quote refreshes, and app restarts never rewrite existing historical snapshots.

## Portfolio Intelligence experience
- [x] Add an integrated executive overview with current wealth, observed evolution, return/benchmark context, allocation, dividends, goals/deviations, and alerts where source data supports them.
- [x] Add historical timeline and filters for 1 month, 3 months, 6 months, 1 year, and all available history.
- [x] Add detailed analysis for asset/class allocation, observed return contributions, transactions/dividends, and goal deviations where the stored snapshots support the calculation.
- [x] Add comparison between two selected snapshots/dates.
- [x] Clearly distinguish measured, calculated, estimated, and unavailable values; never label estimates as verified historical returns.
- [x] Do not interpolate missing portfolio observations or draw synthetic daily portfolio values.

## Benchmarks
- [x] Reuse existing benchmark sources and preserve their existing reference-series labeling.
- [x] Compare benchmark returns only over the exact interval between two selected snapshots, using available observations that support the period and a disclosed calculation basis.
- [x] Show unavailable benchmark periods explicitly rather than fabricating values.

## Portability and verification
- [x] Implement complete local JSON export and restore, including versioning and stable IDs.
- [x] JSON restore merges by ID, never overwrites destination records, and reports same-ID content conflicts after showing an import preview.
- [x] Implement CSV ZIP export with the six approved files, documented columns, relationship IDs, explicit currencies, and UTF-8.
- [x] Implement PDF executive report locally with explicit data-quality caveats.
- [x] Add tests for duplicate daily captures, local date boundaries, timezone changes, quote failures, unavailable quotes, FX failures with USD positions, manual captures, immutability, deletion confirmation, storage capacity/write failures, import isolation, export/restore merge conflicts, benchmark gaps, and privacy/network isolation.
- [ ] Verify Web and Android persistence independently.
- [x] Verify no financial snapshot or export data is sent over the network and no personal financial data enters Git.

## Verification evidence

- Flutter 3.50.3, Dart 3.14.3. The VM suite passed 73 tests. The Chromium run passed 14 tests in history_web_test, history_test, history_analysis_test and history_widget_test.
- history_test covers capture eligibility, local dates and offsets, immutable copies, storage errors, unknown versions, blocked refreshes, retry and merge. history_widget_test covers local actions, comparison, import isolation and delete confirmation.
- history_analysis_test checks sparse periods, aligned and unavailable benchmarks, contributions, ZIP contents and PDF generation. history_privacy_test checks history code for network clients and logging. Quote transport tests use synthetic symbols and inspect request parameters.
- history_web_test verifies localStorage replacement, stale writers and quota failure in Chromium. history_io_test exercises real temporary files with a simulated Android directory and capacity channel. Native Android SDK build and device persistence remain unverified. No release build or publication.
