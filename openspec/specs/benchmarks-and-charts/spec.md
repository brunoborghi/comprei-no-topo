# Benchmarks and charts

Charts use `fl_chart`. The long-run comparison is a file shipped with the app. Live prices are a separate, optional refresh.

## Requirements

### Requirement: Bundled monthly benchmarks

When `assets/benchmarks_monthly.json` parses, the app MUST chart the Carteira series against CDI, IPCA, IFIX, IBOV, and IVVB11 as cumulative percent from the February 2020 base. The user MUST be able to toggle series and switch the window (12 months, 36 months, 60 months, and the full series). The caption MUST name the public sources and MUST call the Carteira line a reference series, not a live broker export.

The headline "desde Mar/2020" on Resumo MUST use the last Carteira point of that file when the file loads, and the portfolio's own price-based return otherwise.

#### Scenario: Benchmark file present

- **GIVEN** a valid benchmarks file whose Carteira series ends at a known percent
- **WHEN** Resumo is visible
- **THEN** the return-since-March-2020 figure equals that ending percent

#### Scenario: Benchmark file missing or invalid

- **GIVEN** the benchmarks asset cannot be parsed
- **WHEN** the app finishes loading
- **THEN** the rest of the portfolio still opens and the headline return falls back to the cost-weighted snapshot return

### Requirement: Portfolio charts

Resumo MUST chart net invested capital (buys minus sells, USD converted at the current rate) against current patrimônio, and MUST chart sleeve weights. Proventos MUST chart the monthly and yearly income series from `monthlyDividendsHistory`. Charts MUST render in the dark and light themes and MUST NOT depend on a network call.

#### Scenario: Invested-capital line

- **GIVEN** at least one dated trade
- **WHEN** the evolution card is visible
- **THEN** the line is the running net of compras and vendas by month, and the latest point can be compared with current patrimônio

### Requirement: Live quotes are optional

Refresh MUST request Yahoo Finance for BRL stocks, FIIs, and BDRs as `TICKER.SA`, US tickers with dots turned into dashes, Bitcoin as `BTC-BRL` when the position is cripto, and `BRL=X` for the FX rate. Renda Fixa, Previdência, and Tesouro MUST NOT be sent to Yahoo. A successful price MUST replace `currentPrice` and the day change, then persist. Failure of the whole batch on Web MUST tell the user that the browser blocked Yahoo (CORS) and that Android can refresh. Snapshot prices MUST remain when a symbol fails.

#### Scenario: Web blocked by CORS

- **GIVEN** the web build and a browser that blocks the quote request
- **WHEN** the user refreshes quotes
- **THEN** the portfolio keeps snapshot prices and the status text explains the browser block

#### Scenario: Android refresh

- **GIVEN** the Android app and a reachable quote for an open B3 ticker
- **WHEN** the user refreshes quotes
- **THEN** that position's current price updates and the status text reports how many symbols succeeded
