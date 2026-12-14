# Portfolio intelligence and local history

## Why

The current app shows the portfolio's present composition and derives some indicators from the imported snapshot and transactions. It does not preserve a time series of periodic portfolio valuations. The bundled benchmark series is a reference series, not a broker-exported history of this user's portfolio. As a result, the app cannot reliably show how the user's actual wealth and allocation evolved over time.

The user approved an integrated Portfolio Intelligence experience backed by immutable historical snapshots stored exclusively on the current device.

## User outcome

The user can understand the current portfolio at a glance, investigate its historical evolution, compare observed portfolio performance with available benchmarks, and keep or move a portable local history without sending financial data to external services.

## Scope

- Capture one automatic portfolio snapshot per local calendar day, at the first app opening of that day.
- Wait for a successful refresh of every position for which a quote is available before automatic capture. Positions without an available quote or without trading at that moment are recorded as exceptions and do not block capture. A quoteable position that fails to refresh blocks that attempt; the app may retry after a later successful refresh during the same local day.
- Allow additional manual snapshots at any time.
- Store snapshots locally on the device/browser only. Do not add a backend, account, sync, analytics, or remote financial-data transfer.
- Preserve the approved minimum snapshot content: total wealth and value by asset class; individual positions, quantities, average prices, current prices, market values and available returns; allocation percentages; received dividends and available dividend history; capture timestamp, origin, quote status, and assets whose quotes were unavailable. Preserve the FX rate used for BRL conversion as needed to interpret USD holdings.
- Keep snapshots immutable. Explicit user-confirmed deletion is allowed; editing snapshot values is not. Later imports or portfolio changes must not rewrite prior snapshots.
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
- Calendar boundary: local date/time of the device.
- Automatic capture waits for quote refresh success for all positions with an available quote; assets without a quote or without trading are separately identified.
- Snapshot content and three integrated experience layers were approved in the conversation on 2026-12-14.
- Snapshots are immutable; deletion requires explicit confirmation; import of retroactive transactions does not modify prior records.
- JSON, CSV, and PDF export are local; JSON supports restoring the history on another device.

## Design questions to resolve before implementation

- Restore semantics when the destination device already has history: merge by stable snapshot ID (recommended) or replace the destination history.
- Local retention and storage-capacity behavior, especially for long histories and browser storage quotas.
- Exact benchmark alignment and return methodology for irregular snapshot dates; the UI must disclose unavailable data and must not imply interpolated observations.
- PDF report layout and the exact CSV schema.

## Capabilities affected

- `portfolio-history` (new)
- `portfolio-overview` (modified)
- `benchmarks-and-charts` (modified)

## Privacy invariant

All financial history, snapshot content, exports, and restore operations remain on the device/browser. The repository must contain no real portfolio snapshots or personal financial data.