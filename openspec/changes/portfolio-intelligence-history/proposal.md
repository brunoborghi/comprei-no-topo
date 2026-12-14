# Portfolio intelligence and local history

## Why

The current app shows the portfolio's present composition and derives some indicators from the imported snapshot and transactions. It does not preserve a time series of periodic portfolio valuations. The bundled benchmark series is a reference series, not a broker-exported history of this user's portfolio. As a result, the app cannot reliably show how the user's actual wealth and allocation evolved over time.

The user approved an integrated Portfolio Intelligence experience backed by immutable historical snapshots stored exclusively on the current device.

## User outcome

The user can understand the current portfolio at a glance, investigate its historical evolution, compare observed portfolio performance with available benchmarks, and keep or move a portable local history without sending financial data to external services.

## Scope

- Capture one automatic portfolio snapshot per local calendar day, at the first app opening of that day.
- Wait for a successful refresh of every position for which a quote is available before automatic capture. Positions without an available quote or without trading are recorded as exceptions and do not block capture. A quoteable position that fails to refresh blocks that attempt; retry after a later successful refresh during the same local day.
- If the portfolio contains USD positions, block automatic capture when a valid, updated USD/BRL exchange rate cannot be obtained. Do not use a stale FX rate for the BRL portfolio valuation.
- Allow additional manual snapshots at any time.
- Store snapshots locally on the device/browser only. Do not add a backend, account, sync, analytics, or remote financial-data transfer.
- Preserve the approved minimum snapshot content: total wealth and value by asset class; individual positions, quantities, average prices, current prices, market values and available returns; allocation percentages; received dividends and available dividend history; capture timestamp, origin, quote status, and assets whose quotes were unavailable. Preserve the FX rate used for BRL conversion.
- Keep snapshots immutable. Explicit user-confirmed deletion is allowed; editing snapshot values is not. Later imports or portfolio changes must not rewrite prior snapshots.
- Do not automatically delete historical records. Monitor local storage capacity, warn when it approaches its limit, and preserve existing records if a new capture cannot be stored. Allow the user to export history manually to free space.
- Integrate executive overview, historical evolution, and benchmark comparison into the Portfolio Intelligence experience.
- Provide a history timeline, capture status, manual capture, comparison between two dates, and local export/restore actions.
- Export locally as JSON (complete backup and restore), CSV (analysis), and PDF (visual report).

## Out of scope

- Any server-side storage, account, cloud sync, telemetry, analytics, or transmission of portfolio positions, balances, transactions, snapshots, or exports.
- Automatic daily snapshots at multiple times per day.
- Reconstructing unobserved daily portfolio values between snapshots or presenting interpolated values as measured history.
- Changes to the existing quote provider or Worker architecture beyond using the app's existing quote refresh result to gate capture.
- Production Android release or Play Store publication.

## Adopted decisions

- Automatic capture: once per day, at the first app opening.
- Calendar boundary: local date/time of the device, respecting its timezone.
- Automatic capture waits for successful refresh of all quoteable positions. Positions without an available quote or not trading are recorded as exceptions.
- A failed refresh for any quoteable position blocks that automatic attempt; retry after a later successful refresh during the same local day.
- If USD positions exist and a valid updated FX rate is unavailable, automatic capture is blocked. A stale FX rate must not be used for BRL valuation.
- Snapshot content and the three integrated experience layers were approved in the conversation on 2026-12-14.
- Snapshots are immutable; deletion requires explicit confirmation; retroactive imports do not modify prior records.
- No automatic retention/deletion policy. Warn as local storage approaches capacity; on write failure preserve existing records and explain the failure.
- JSON restore merges records by stable ID: add different IDs; treat equal IDs as the same record; never overwrite an existing record; report same-ID content conflicts without silent changes; show an import preview.
- Benchmark comparison uses the exact interval between two real snapshots. Use benchmark observations available for the corresponding interval; do not interpolate or fabricate missing data. Identify unavailable comparisons explicitly.
- PDF: executive report with wealth summary, performance/benchmarks, allocation, dividends, history metadata, and data-quality caveats.
- CSV: ZIP containing `snapshots.csv`, `positions.csv`, `transactions.csv`, `dividends.csv`, `monthly_dividends.csv`, and `benchmarks.csv`; UTF-8, Excel-compatible, stable identifiers for relationships, and explicit currency fields.
- JSON, CSV, and PDF export are generated locally; JSON supports restoring the history on another device.

## Capabilities affected

- `portfolio-history` (new)
- `portfolio-overview` (modified)
- `benchmarks-and-charts` (modified)

## Privacy invariant

All financial history, snapshot content, exports, and restore operations remain on the device/browser. The repository must contain no real portfolio snapshots or personal financial data.
