# Benchmarks and charts

Delta sobre `openspec/specs/benchmarks-and-charts/spec.md`.

Cripto continua cotável (`BTC-BRL`). O que fica de fora é o feed de notícias, na capacidade `events-calendar-and-news`.

## MODIFIED Requirements

### Requirement: Live quotes are optional

Refresh MUST request Yahoo Finance for BRL stocks, FIIs, and BDRs as `TICKER.SA`, US tickers with dots turned into dashes, Bitcoin as `BTC-BRL` when the position is cripto, and `BRL=X` for the FX rate. Renda Fixa, Previdência, and Tesouro MUST NOT be sent to Yahoo. A successful price MUST replace `currentPrice` and the day change, then persist. Failure of one symbol MUST keep that position's snapshot price. The status text MUST stay literal.

On Android, refresh MUST keep calling Yahoo directly. On Web, when `workerUrl` and the local token are both set, refresh MUST call `GET /v1/quote` with one symbol per request, using the bearer token, and MUST NOT send the portfolio. The Worker MUST fetch only `query1.finance.yahoo.com` and `query2.finance.yahoo.com`, MUST cache a successful quote for 15 minutes per symbol, and MUST reject a request that carries more than one symbol. On Web, when `workerUrl` is empty, or the token is empty, a blocked quote request MUST tell the user that the browser blocked Yahoo (CORS) and that Android can refresh, with the sentence already in the app: "Navegador bloqueou o Yahoo Finance (CORS) — no app Android funciona".

#### Scenario: Web blocked by CORS

- **GIVEN** the web build, an empty `workerUrl`, and a browser that blocks the quote request
- **WHEN** the user refreshes quotes
- **THEN** the portfolio keeps snapshot prices and the status text explains the browser block with the literal CORS sentence

#### Scenario: Web through the Worker

- **GIVEN** the web build, a saved `workerUrl`, a saved token, and an open PETR4 position
- **WHEN** the user refreshes quotes
- **THEN** the app requests `GET /v1/quote` with the single symbol `PETR4.SA`
- **THEN** a successful price replaces that position's current price

#### Scenario: One symbol at a time

- **GIVEN** several quoted positions
- **WHEN** the user refreshes quotes on the web build with the Worker configured
- **THEN** no request carries more than one symbol, and Renda Fixa, Previdência, and Tesouro are not requested

#### Scenario: Android refresh

- **GIVEN** the Android app and a reachable quote for an open B3 ticker
- **WHEN** the user refreshes quotes
- **THEN** that position's current price updates by a direct Yahoo request and the status text reports how many symbols succeeded
