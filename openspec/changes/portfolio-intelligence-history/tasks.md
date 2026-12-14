# Implementation tasks

## Local history and capture
- [ ] Define a versioned historical-snapshot envelope with stable ID, capture instant, device-local calendar date/time-zone context, origin (automatic/manual), quote-refresh status, unavailable-quote exceptions, FX rate, and full portfolio snapshot.
- [ ] Implement a platform-aware local history store for Web and Android; verify atomic writes, capacity limits, corruption recovery, and migration behavior.
- [ ] Implement daily automatic-capture eligibility using the device's local calendar date.
- [ ] Gate automatic capture on a successful quote refresh for every position for which a quote is available; separately record positions with no quote or no trading.
- [ ] If USD positions exist, require a valid updated USD/BRL rate before automatic capture; do not use stale FX values.
- [ ] Retry a blocked daily capture after a later successful quote and FX refresh during the same local day; never create more than one automatic snapshot per local day.
- [ ] Add manual capture without replacing or mutating existing records.
- [ ] Add explicit-confirmation deletion; do not provide value editing.
- [ ] Never automatically delete snapshots. Warn near local storage capacity; if a write fails, preserve existing records and report that the new snapshot was not saved.
- [ ] Ensure portfolio imports, transaction edits, quote refreshes, and app restarts never rewrite existing historical snapshots.

## Portfolio Intelligence experience
- [ ] Add an integrated executive overview with current wealth, observed evolution, return/benchmark context, allocation, dividends, goals/deviations, and alerts where source data supports them.
- [ ] Add historical timeline and filters for 1 month, 3 months, 6 months, 1 year, and all available history.
- [ ] Add detailed analysis for asset/class allocation, observed return contributions, transactions/dividends, and goal deviations where the stored snapshots support the calculation.
- [ ] Add comparison between two selected snapshots/dates.
- [ ] Clearly distinguish measured, calculated, estimated, and unavailable values; never label estimates as verified historical returns.
- [ ] Do not interpolate missing portfolio observations or draw synthetic daily portfolio values.

## Benchmarks
- [ ] Reuse existing benchmark sources and preserve their existing reference-series labeling.
- [ ] Compare benchmark returns only over the exact interval between two selected snapshots, using available observations that support the period and a disclosed calculation basis.
- [ ] Show unavailable benchmark periods explicitly rather than fabricating values.

## Portability and verification
- [ ] Implement complete local JSON export and restore, including versioning and stable IDs.
- [ ] JSON restore merges by ID, never overwrites destination records, and reports same-ID content conflicts after showing an import preview.
- [ ] Implement CSV ZIP export with the six approved files, documented columns, relationship IDs, explicit currencies, and UTF-8.
- [ ] Implement PDF executive report locally with explicit data-quality caveats.
- [ ] Add tests for duplicate daily captures, local date boundaries, timezone changes, quote failures, unavailable quotes, FX failures with USD positions, manual captures, immutability, deletion confirmation, storage capacity/write failures, import isolation, export/restore merge conflicts, benchmark gaps, and privacy/network isolation.
- [ ] Verify Web and Android persistence independently.
- [ ] Verify no financial snapshot or export data is sent over the network and no personal financial data enters Git.
