# Holdings and rebalancing

## Purpose

Carteira lists every open position inside its sleeve and compares the sleeve, and each asset, with the targets stored on the snapshot.

## Requirements

### Requirement: Positions grouped by class

Carteira MUST group open positions by `assetClass`, in `classOrder`, then any unknown class. A position is open when its quantity is missing or positive and its BRL value is at least one cent. Empty classes MUST be omitted. Each sleeve header MUST show BRL total, current percent of the portfolio, and `classTargets` percent when one exists.

The sleeves the demo and the model know are FIIs, Ações BR, Renda Fixa, Previdência, Stocks EUA, Tesouro Direto, BDRs, and Cripto.

#### Scenario: Filter and search

- **GIVEN** positions in more than one class
- **WHEN** the user filters to one class or types a ticker or name
- **THEN** only matching open positions remain, and a search with no hits shows an empty state

### Requirement: Valuation rules

Renda Fixa and Previdência MUST be valued at `balance`. Other positions with quantity and current price MUST be valued at quantity × price, converted from USD at the current USD/BRL rate when `currency` is `USD`. Tesouro follows the quantity × price rule. Price variation MUST be current price versus average price when both exist.

#### Scenario: Dollar position

- **GIVEN** a USD stock with quantity and price and a known USD/BRL rate
- **WHEN** the portfolio total is calculated
- **THEN** that position contributes quantity × price × the rate, in BRL

### Requirement: Logos

Each known ticker MUST render the bundled file in `assets/logos/` (37 marks). Renda Fixa tickers starting with `RDB-NU`, Tesouro tickers, Previdência tickers starting with `PREV`, and Cripto MUST use the class logo (Nubank, Tesouro, Previdência, Bitcoin). An unknown ticker MUST use a monogram and MUST NOT request a logo over the network.

#### Scenario: Offline logo

- **GIVEN** a position in PETR4
- **WHEN** the row is painted with no network
- **THEN** `assets/logos/PETR4.svg` is shown inside the rounded mark

### Requirement: Rebalance targets and aporte

Each position MUST show its current weight next to `idealPercent`. The aporte card MUST suggest buys only for open positions whose `idealPercent` is above the current weight, allocate the typed amount toward the largest gaps (at most eight names), and round BRL share counts down to whole shares. USD stocks and Cripto MAY be fractional. The suggestion MUST NOT place an order; it only previews the next contribution.

#### Scenario: Underweight name

- **GIVEN** a position whose ideal weight is above its current weight and a positive aporte amount
- **WHEN** the user asks for the suggestion
- **THEN** that position can appear in the suggestion with a BRL amount and, when it is quoted, a share count

### Requirement: Editing goals

Config MUST let the user change target patrimônio, target monthly dividends, and the monthly contribution. The new values MUST persist locally and feed Resumo, the aporte card, and the dividend goal.

#### Scenario: Change the contribution

- **GIVEN** a saved monthly contribution
- **WHEN** the user saves a new contribution in Config
- **THEN** the aporte default and the goals card use the new amount after restart
