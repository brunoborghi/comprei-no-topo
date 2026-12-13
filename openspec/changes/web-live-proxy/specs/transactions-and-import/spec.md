# Transactions and import

Delta sobre `openspec/specs/transactions-and-import/spec.md`.

O token do Worker não é campo do snapshot. A URL é.

## ADDED Requirements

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
