## ADDED Requirements

### Requirement: Local historical snapshots

The app MUST store historical portfolio snapshots exclusively in local storage on the current device or browser.

#### Scenario: Capture metadata

- **GIVEN** an eligible portfolio
- **WHEN** the app writes an observation
- **THEN** The app MUST NOT send snapshot contents, positions, balances, transactions, dividends, or exported financial history to a remote service. Each record MUST contain an independent copy of the portfolio snapshot and the metadata needed to interpret it: stable record ID, capture instant, device-local date context and timezone, capture origin (automatic or manual), quote-refresh status, unavailable-quote exceptions, and the FX rate used for BRL conversion when applicable.

#### Scenario: Local-only persistence

- **GIVEN** a user has a real portfolio loaded
- **WHEN** the app creates and persists a historical snapshot
- **THEN** the record is written only to the current device/browser storage
- **THEN** no portfolio or snapshot data is sent to a backend, Worker, analytics service, or other remote endpoint

#### Scenario: Preserve conversion context

- **GIVEN** the portfolio contains USD-denominated positions
- **WHEN** a historical snapshot is created
- **THEN** the record preserves the valid FX rate used to express the portfolio value in BRL

### Requirement: Once-daily automatic capture

The app MUST attempt automatic capture at the first app opening of each device-local calendar day. It MUST create no more than one automatic snapshot for that local date. A manual snapshot MUST NOT prevent the automatic snapshot for that date.

#### Scenario: First opening of the day

- **GIVEN** no automatic snapshot exists for the device-local date
- **WHEN** the app opens and all quote and FX freshness conditions are satisfied
- **THEN** one automatic snapshot is created and tagged as automatic

#### Scenario: Automatic snapshot already exists

- **GIVEN** an automatic snapshot already exists for the device-local date
- **WHEN** the app opens again on the same local date
- **THEN** no second automatic snapshot is created

#### Scenario: Manual snapshot does not consume daily capture

- **GIVEN** the user manually creates a snapshot before the first eligible automatic capture of the day
- **WHEN** the daily automatic capture condition is later satisfied
- **THEN** the app creates the daily automatic snapshot as a separate record

### Requirement: Quote and FX freshness gate

Automatic capture MUST wait until every position for which a quote is available has been refreshed successfully in the current refresh attempt.

#### Scenario: Currency freshness

- **GIVEN** a portfolio with USD positions
- **WHEN** the app evaluates a daily capture
- **THEN** Positions for which no quote is available or which are not trading at that moment MUST be identified separately and MUST NOT block capture. If a quoteable position fails to refresh, the app MUST NOT create an automatic snapshot from stale prices for that attempt; it MAY retry after a later successful refresh during the same local date.

If the portfolio contains USD-denominated positions, automatic capture MUST also require a valid, updated USD/BRL exchange rate from the current refresh cycle. If that FX update is unavailable or fails, automatic capture MUST be blocked; a stale FX rate MUST NOT be used.

#### Scenario: All quoteable positions and FX refreshed

- **GIVEN** every position with an available quote is refreshed successfully in the current attempt
- **AND** every required USD/BRL conversion rate is valid and updated in the current refresh cycle
- **WHEN** the daily automatic capture is evaluated
- **THEN** the app may create the automatic snapshot

#### Scenario: Position has no available quote

- **GIVEN** a position has no quote source or is not trading at that moment
- **WHEN** the daily automatic capture is evaluated
- **THEN** the position is marked as an exception and does not block capture

#### Scenario: A quoteable position fails

- **GIVEN** at least one position has an available quote but its refresh fails
- **WHEN** the daily automatic capture is evaluated
- **THEN** no automatic snapshot is created from that attempt
- **THEN** the daily capture remains eligible for a later successful refresh on the same local date

#### Scenario: Required FX refresh fails

- **GIVEN** the portfolio contains USD-denominated positions
- **AND** the current USD/BRL refresh fails or returns an invalid rate
- **WHEN** the daily automatic capture is evaluated
- **THEN** no automatic snapshot is created
- **THEN** the app may retry after a later successful FX refresh during the same local date

### Requirement: Approved snapshot content

Each snapshot MUST preserve total portfolio wealth and value by asset class; individual positions, quantities, average prices, current prices, market values, and available returns; allocation percentages by asset and class; received dividends and available dividend history; and the capture metadata defined in this capability. Values that cannot be calculated from available source data MUST be marked unavailable rather than fabricated.

#### Scenario: Complete portfolio observation

- **GIVEN** a portfolio with positions, transactions, and dividend history
- **WHEN** a snapshot is created
- **THEN** it preserves the approved portfolio values, position details, allocation, dividend information, and capture metadata

#### Scenario: Missing metric

- **GIVEN** a metric cannot be calculated from the snapshot's source data
- **WHEN** the historical record is displayed
- **THEN** the metric is marked unavailable and is not replaced with an invented value

### Requirement: Immutable records and retention

Historical snapshots MUST be immutable after creation.

#### Scenario: Capacity and retention

- **GIVEN** a history store approaching capacity
- **WHEN** a new snapshot is attempted
- **THEN** The app MUST NOT edit snapshot values when the current portfolio changes, quotes refresh, or retroactive transactions are imported. The user MAY delete a record only after explicit confirmation. The app MUST NOT provide an action to edit snapshot values.

The app MUST NOT automatically delete historical records. It MUST monitor available local storage capacity where the platform exposes that information, warn when storage approaches its limit, and preserve all existing records if a new write fails. A failed write MUST be reported without silently discarding older records.

#### Scenario: Later portfolio update

- **GIVEN** a historical snapshot exists
- **WHEN** the user imports transactions, changes positions, or refreshes current quotes
- **THEN** the historical snapshot remains byte-for-byte or semantically unchanged

#### Scenario: Delete with confirmation

- **GIVEN** a historical snapshot exists
- **WHEN** the user requests deletion
- **THEN** the app asks for explicit confirmation before removing the record

#### Scenario: Storage limit reached

- **GIVEN** local storage cannot accept another snapshot
- **WHEN** a new capture is attempted
- **THEN** all existing snapshots remain preserved
- **THEN** the app informs the user that the new capture was not saved and suggests local export to free space

### Requirement: Historical evolution without fabricated observations

The app MUST plot actual saved portfolio snapshots as historical observations. It MUST NOT interpolate or synthesize daily portfolio values between snapshots. It MUST support the approved period filters: 1 month, 3 months, 6 months, 1 year, and all available history. The app MUST support comparing two selected snapshots/dates.

#### Scenario: Sparse history

- **GIVEN** snapshots exist on two dates with missing days between them
- **WHEN** the historical chart is displayed
- **THEN** it plots only the two observed values and does not invent daily points

#### Scenario: Period with no observations

- **GIVEN** no snapshot exists within the selected period
- **WHEN** the user selects that period
- **THEN** the app communicates that historical data is unavailable for that range

### Requirement: Local JSON export and conflict-safe restore

The app MUST generate a complete, versioned JSON archive locally, including stable record IDs and all history metadata.

#### Scenario: Restore preview

- **GIVEN** a local JSON backup
- **WHEN** the user starts a merge
- **THEN** Restore MUST be a local merge, not replacement: records with different IDs are added; matching IDs are treated as the same record and are not duplicated; existing destination records MUST NOT be overwritten. If a matching ID has different content, the destination record MUST be preserved and the conflict reported. Before applying the merge, the app MUST show a preview of records to add, already present, and conflicting. Export and restore MUST NOT transmit financial data to a remote service.

#### Scenario: JSON backup

- **GIVEN** one or more historical snapshots exist
- **WHEN** the user exports JSON
- **THEN** a complete archive is generated locally with stable record IDs and metadata

#### Scenario: Restore on another device

- **GIVEN** a valid JSON archive exported from another device
- **WHEN** the user previews and confirms restoration
- **THEN** new records become available locally on the destination device without replacing its existing history

#### Scenario: Duplicate and conflict handling

- **GIVEN** the destination contains a record with the same ID as an imported record
- **WHEN** the restore preview is calculated
- **THEN** equal records are classified as already present
- **AND** records with different content are classified as conflicts
- **THEN** neither category overwrites the destination record

### Requirement: Local CSV and PDF export

The app MUST generate CSV and PDF exports locally without sending financial data to a remote service.

#### Scenario: Report contents

- **GIVEN** a saved history
- **WHEN** the user requests a local report
- **THEN** CSV export MUST be a ZIP containing `snapshots.csv`, `positions.csv`, `transactions.csv`, `dividends.csv`, `monthly_dividends.csv`, and `benchmarks.csv`. The files MUST use UTF-8, be compatible with Excel, include stable identifiers for relationships, and identify currency explicitly for monetary values.

PDF export MUST be a locally generated executive report containing wealth summary, performance and available benchmark comparison, allocation, dividends, capture history/metadata, and explicit data-quality caveats.

#### Scenario: CSV archive

- **GIVEN** historical snapshots exist
- **WHEN** the user exports CSV
- **THEN** a ZIP containing all six approved CSV files is generated locally

#### Scenario: PDF report

- **GIVEN** historical snapshots exist
- **WHEN** the user exports PDF
- **THEN** the executive report is generated locally and identifies unavailable or estimated data
