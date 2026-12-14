# Transactions and import

## Purpose

Lançamentos is the trade blotter. Config is the only way in or out of a full snapshot. Both stay on the device.

## Requirements

### Requirement: Record a trade

The user MUST be able to add a compra or a venda with date, ticker, class, quantity, unit price, currency, and an optional note.

#### Scenario: Trade attribution

- **GIVEN** a valid new trade
- **WHEN** the app records its origin
- **THEN** The trade MUST be stored on the snapshot and MUST update the matching position: buys increase quantity and recompute average price; sells decrease quantity and MUST NOT take it below zero. Renda Fixa and Previdência MUST move `balance` by the cash amount instead of a share count. A new ticker MUST create a position. The source label of a trade entered in the app MUST be "App Comprei no Topo".

#### Scenario: Buy more of an existing stock

- **GIVEN** an open position with a known quantity and average price
- **WHEN** the user saves a compra of that ticker
- **THEN** quantity increases by the trade quantity and the average price is the weighted average of the old lot and the new lot

#### Scenario: Invalid form

- **GIVEN** the new-trade form
- **WHEN** the user tries to save without a ticker, or with a non-positive quantity or price
- **THEN** the trade is not added and the form explains what is missing

### Requirement: Blotter filters

The list MUST show trades newest first and MUST filter by text (ticker or note), class, and compra versus venda. Totals MUST convert USD trades at the current USD/BRL rate.

#### Scenario: Search

- **GIVEN** trades for several tickers
- **WHEN** the user types one ticker
- **THEN** only that ticker's trades remain and the buy and sell totals match them

### Requirement: JSON import and export

Config MUST import a snapshot from a `.json` file or from pasted text, replace the in-memory portfolio, recompute USD/BRL from the file when it can, and persist the result locally.

#### Scenario: Platform file access

- **GIVEN** a local snapshot
- **WHEN** the user imports or exports through the platform picker
- **THEN** The file MUST be rejected with a visible error when it is not an object or has no `positions` array. Export MUST write the current snapshot, pretty-printed, under the file name `comprei-no-topo-YYYY-MM-DD.json`, and MUST copy that JSON to the clipboard when the save dialog cannot run. Copy MUST always put the same JSON on the clipboard.

Import and export MUST work on Web and on Android through the platform file picker. Bytes MUST be read with `readAsBytes` so the web build does not depend on a filesystem path.

#### Scenario: Round-trip

- **GIVEN** a snapshot the app can already show
- **WHEN** the user exports it and imports that file again
- **THEN** position count, trade count, and dividend count match the exported snapshot

#### Scenario: Not a snapshot

- **GIVEN** JSON without a `positions` list
- **WHEN** the user imports it
- **THEN** the current portfolio is unchanged and the error says the file is not a Comprei no Topo snapshot

### Requirement: Restore the bundled demo

Config MUST offer to replace local data with `assets/initial_snapshot.json` after a confirmation that names it as the demo and warns that manual trades and imports will be lost. Cancel MUST leave the local snapshot untouched.

#### Scenario: Confirm restore

- **GIVEN** a portfolio the user imported
- **WHEN** the user confirms restore
- **THEN** the bundled demo is showing and is saved as the local snapshot

### Requirement: Endereço do Worker no snapshot

`Snapshot.fromJson` MUST aceitar a ausência de `workerUrl`. Quando o campo vem preenchido com um `https` sem usuário na URL, `toJson` MUST gravar essa mesma string. `toJson` MUST NOT gravar o token do Worker, em nenhum campo. O snapshot embarcado `assets/initial_snapshot.json` MUST NOT conter `workerUrl`. Importar um arquivo MUST aplicar a `workerUrl` desse arquivo. Restaurar a demo MUST deixar `workerUrl` vazia e MUST NOT apagar o token guardado nas configurações locais.

#### Scenario: Export com URL e sem token

- **GIVEN** uma `workerUrl` salva e um token salvo no aparelho
- **WHEN** o usuário exporta o snapshot
- **THEN** o JSON contém `workerUrl` e não contém o token

#### Scenario: Import traz a URL

- **GIVEN** um arquivo de snapshot com `workerUrl` e um token já salvo no aparelho
- **WHEN** o usuário importa o arquivo
- **THEN** a URL passa a ser a do arquivo e o token local permanece

#### Scenario: Demo sem URL

- **GIVEN** o snapshot embarcado
- **WHEN** o app restaura a demo
- **THEN** `workerUrl` fica vazia

#### Scenario: Round-trip preserva a URL

- **GIVEN** um snapshot com `workerUrl`, posições, lançamentos e proventos
- **WHEN** ele passa por `toJson` e `fromJson`
- **THEN** a URL e as contagens de posições, lançamentos e proventos permanecem

### Requirement: No personal data in the repository

The app MUST NOT upload the snapshot. The only portfolio file tracked in Git MUST be the demo `assets/initial_snapshot.json`. Exported `comprei-no-topo-*.json` files and `*.local.json` MUST stay gitignored. Real portfolios exist only in browser storage or the app documents directory.

#### Scenario: Export stays local

- **GIVEN** the user exports a snapshot
- **WHEN** the file is saved
- **THEN** it is written to a location the user picked, or copied to the clipboard, and is not sent to a server of this app
