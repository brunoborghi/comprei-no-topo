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
5. The historical chart plots only actual snapshot observations. Gaps remain gaps.
6. Every displayed performance metric must identify its basis and data availability. Price-only variation, total return, cash flows, FX conversion, and benchmark return must not be conflated.
7. Financial data and all history operations remain local. No network endpoint may receive the snapshot or its contents.

## Open design decisions

- Define merge-versus-replace semantics for restoring a JSON archive onto a device that already has records.
- Define a storage strategy and user-visible behavior when the browser/device reaches its local quota.
- Define the benchmark alignment and calculation method for snapshot dates that do not coincide with monthly benchmark observations.
- Define PDF layout and CSV columns/units before implementation.
