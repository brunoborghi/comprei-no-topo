# Design notes

## Existing architecture constraints

- One Flutter application serves Web and Android.
- The current portfolio snapshot schema is defined in `lib/models.dart`.
- Current local persistence is platform-specific through `lib/storage.dart`: Web uses `shared_preferences`; Android writes a local JSON file.
- Quote refresh is implemented in `lib/quotes.dart` and `AppState.refreshQuotes()`. The current result reports aggregate success/failure counts; implementation must verify per-position outcomes before treating a capture as eligible.
- The app's current benchmark file is a bundled monthly reference series. It is not a historical valuation series for the user's actual portfolio.
- Current app state includes quote and FX timestamps/rates outside the serialized `Snapshot`; the history envelope must preserve the conversion context required to interpret each observation.

## Design principles

1. Historical records are append-only observations, not a second editable portfolio.
2. The current portfolio remains the active working state. Historical records must be independent copies, not references to mutable `Position` objects.
3. Automatic capture is idempotent per device-local calendar date. Manual captures are additional records and do not consume or replace the daily automatic slot.
4. A failed refresh of any quoteable position must not silently produce an automatic record using stale prices. A position with no quote source or no trading is an explicit exception, not a failed refresh.
5. If USD positions exist, an updated valid USD/BRL rate is mandatory for automatic capture. Missing or failed FX refresh blocks capture; never substitute a stale FX rate.
6. Do not automatically delete old snapshots. Monitor storage capacity, warn before the quota is exhausted, and if a write fails retain all existing records and report that the new capture was not saved.
7. The historical chart plots only actual snapshot observations. Gaps remain gaps.
8. Benchmark performance is aligned to the exact interval between selected real snapshots. Only benchmark data that supports that interval and calculation basis may be compared; missing observations remain unavailable.
9. Every displayed performance metric must identify its basis and data availability. Price-only variation, total return, cash flows, FX conversion, and benchmark return must not be conflated.
10. Financial data and all history operations remain local. No network endpoint may receive the snapshot or its contents.

## Restore semantics

- JSON restore is a local merge, never a replacement of destination history.
- Different stable IDs are imported.
- Matching IDs represent the same record and are not duplicated.
- Existing records are never overwritten.
- If the same ID has different content, preserve the destination record and report the conflict.
- Show a preview of records to add, already present, and conflicting before applying the import.

## Export formats

- PDF is a locally generated executive report: wealth summary, performance and available benchmark comparison, allocation, dividends, capture history/metadata, and explicit data-quality caveats.
- CSV export is a ZIP with `snapshots.csv`, `positions.csv`, `transactions.csv`, `dividends.csv`, `monthly_dividends.csv`, and `benchmarks.csv`. Files use UTF-8, Excel-compatible conventions, stable relationship IDs, and explicit currency fields.
- JSON is a complete versioned backup and restore format.

## Open design decisions

None of the user-facing product decisions remain open. Implementation must still validate platform-specific storage limits, data-model compatibility, quote/FX freshness semantics, and benchmark data availability in code and tests. If the existing implementation cannot support an approved behavior without changing its architecture or privacy boundary, stop and bring the specific trade-off back to the user.
