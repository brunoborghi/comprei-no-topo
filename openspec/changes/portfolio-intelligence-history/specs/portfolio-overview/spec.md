## MODIFIED Requirements

### Requirement: Wealth summary

Resumo MUST show patrimônio in BRL, progress against `portfolio.targetPatrimony`, price variation, and the reference return since March 2020 when `assets/benchmarks_monthly.json` loads.

#### Scenario: Executive analysis

- **GIVEN** the current portfolio and any available records
- **WHEN** the user opens intelligence
- **THEN** It MUST show the top five positions by market value, sleeve allocation, invested-capital versus current wealth, the two goals (patrimônio and average monthly dividends), and an aporte suggestion for the configured monthly contribution. The integrated Portfolio Intelligence entry point MUST additionally present the latest observed historical wealth and its evolution when at least two historical snapshots are available, portfolio return context, allocation, dividends, goal deviations, and alerts only where the available data supports them. It MUST distinguish measured, calculated, estimated, and unavailable values.

#### Scenario: Goal progress

- **GIVEN** a snapshot with a positive target patrimônio
- **WHEN** Resumo is visible
- **THEN** the progress bar is current wealth divided by that target, clamped for display, and the remaining amount is shown in BRL

#### Scenario: Historical evolution available

- **GIVEN** at least two historical snapshots exist
- **WHEN** Resumo's Portfolio Intelligence entry point is visible
- **THEN** it presents the observed evolution using those saved records and identifies the observation period

#### Scenario: No historical series yet

- **GIVEN** fewer than two historical snapshots exist
- **WHEN** the Portfolio Intelligence entry point is visible
- **THEN** it presents the current portfolio summary and explains that historical evolution will be available after more snapshots are recorded

#### Scenario: Unsupported metric

- **GIVEN** source data is insufficient to calculate a goal deviation, return, or alert
- **WHEN** the executive overview is displayed
- **THEN** the metric is marked unavailable and is not fabricated

## ADDED Requirements

### Requirement: Integrated portfolio intelligence navigation

The app MUST provide an integrated Portfolio Intelligence experience with an executive overview as the entry point and detailed historical analysis for investigation. The experience MUST include access to the historical timeline, comparison between two dates, and local history actions (manual capture, export, and restore). The existing portfolio navigation and current portfolio workflows MUST remain available.

#### Scenario: Enter detailed analysis

- **GIVEN** the user is on the executive Portfolio Intelligence overview
- **WHEN** the user opens historical analysis
- **THEN** the app presents the detailed evolution and available breakdowns without leaving the portfolio context

#### Scenario: Access history actions

- **GIVEN** the user is in Portfolio Intelligence
- **WHEN** the user opens history actions
- **THEN** the app offers manual capture, local export, restore, and history access
