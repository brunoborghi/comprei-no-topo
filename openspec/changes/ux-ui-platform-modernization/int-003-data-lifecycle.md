# INT-003 — data-lifecycle
Homologação 2026-12-16. Baseline de referência 133518b48a19888e8eafd736a9ca459fbaa3ff2da3e56b910aaa3f9bf11f24eb (CI 49724527999 verde). Branch planejada codex/int-003-data-lifecycle. Bloqueada até integração e CI das dependências; atualizar branch antes de iniciar.
## Contrato
Contrato preview(raw, mode) sem mutação, resultado com versão, erros, duplicatas, conflitos e resumo protegido; commit somente após confirmação vinculada à revisão do estado e conteúdo. Modos distintos mergeHistory/replacePortfolio/restoreBackup; política explícita por coleção, preservar dados não abrangidos. Escrita atômica e rollback; export consentido mesmo clipboard; excluir tokens/segredos. Compatibilidade legado e backup versionado.
## Ownership
lib/state.dart, lib/storage*.dart, lib/privacy_export.dart, lib/history/storage*.dart; coordenar config/lancamentos após INT-001/002; test/integration_contracts/lifecycle/.
## Aceite
preview sem mutação, cancelamento, conflito, versão inválida, revisão obsoleta, roundtrip, falha de escrita e consentimento. Format, analyze, flutter test, Web release, Android DEV, OpenSpec strict; evidência por SHA. Sem dados reais, sync, deploy, merge automático ou dependências não aprovadas.
## Prompt Codex
Leia AGENTS.md, openspec/AGENTS.md, technical-integration-plan.md, este documento, cnt-007.md e relatórios 008–014. Confirme baseline e dependências; inventarie assinaturas e persistência real antes de alterar. Proponha interfaces Dart e schema compatíveis com código existente; não trate nomes conceituais como APIs já existentes. Implemente exclusivamente INT-003 em worktree isolada, respeite ownership e preserve interfaces legadas. Teste migração/rollback e casos de aceite; reporte comandos, resultados, arquivos, riscos e abra PR independente para main. Se contrato compartilhado exigir mudança fora do ownership, pare e registre. Sem merge/deploy.

## Entrega INT-003

Base integrada `fa049a3574d274d788aa0baf26702e6a7ed801c4001c1066f403bc21d011697c` (`main` com PRs #35 `INT-004`, #36 `INT-001` e #37 `INT-002`; CI [#50018182161](https://github.com/brunoborghi/comprei-no-topo/actions/runs/50018182161) verde).

### Contrato Dart (`lib/storage_lifecycle.dart`, `lib/state.dart`, `lib/privacy_export.dart`)

- **Exportação versionada v1**: `AppState.exportBackupJson({DateTime? exportedAt})` produz JSON com `format: "comprei-no-topo-backup"`, `backupVersion: 1`, `exportedAt`, `snapshot`, `preferences` (quando `canEditPreferences`), `layouts` e `history` (quando `history.ready`). Nunca inclui `settings`, `workerToken`, `notices` ou `cnt_privacy_mask_v1`. `exportJson()` permanece exclusivo de `Snapshot`.
- **Consentimento explícito**: `Disclosure.backup` (arquivo, com fallback separado para `Disclosure.copyBackup`) e `Disclosure.copyBackup` (clipboard) exigem `confirmDisclosure` antes de divulgar dados reais e preservam `PrivacyGuard.masked`.
- **Prévia sem mutação**: `AppState.previewDataImport(String raw, DataImportMode mode)` retorna `DataImportPreview` imutável com `schemaVersion`, `formatLabel`, `isLegacy`, `errors`, `duplicates`, `conflicts`, `addedHistory`, `stateRevision`, `contentDigest`, `policies`, `protectedSummary` e `summaryFor(PrivacyGuard)`. Com máscara ativa, o resumo não expõe tickers, valores ou contagens financeiras. Rejeita envelope interno (`settings`), versões desconhecidas e chaves de credencial/privacidade (`workerToken`, `cnt_privacy_mask_v1`, `privacy`, tokens).
- **Confirmação e aplicação sequencial**: `AppState.commitDataImport(DataImportPreview preview, {required bool confirmed, String? expectedDigest})` exige `confirmed == true`, `preview.valid`, digest compatível e mesma revisão (`dataRevision` + fingerprint do histórico). Persiste sequencialmente na fila `_writes` (estado principal → layouts → histórico) sem gravações paralelas; em falha de etapa posterior, executa rollback das etapas já gravadas e mantém o estado em memória intocado.

### Política explícita por coleção

| Coleção | `mergeHistory` | `replacePortfolio` | `restoreBackup` |
| --- | --- | --- | --- |
| `portfolio` | `preserve` | `replace` | `replace` |
| `history` | `merge` (por ID; conflitos preservados) | `preserve` | `merge` se presente, senão `preserve` |
| `preferences` | `preserve` | `preserve` | `replace` se presente, senão `preserve` |
| `layouts` | `preserve` | `preserve` | `replace` se presente, senão `preserve` |
| `privacy` | `preserve` | `preserve` | `preserve` |
| `feedAndNotices` | `preserve` | `replace` | `replace` |
| `workerCredentials` | `preserve` | `preserve` | `preserve` |

### Consumo em VCX-005E / VCX-005G e rollback

- **Lançamentos (`VCX-005E` / `CNT-012`)**: usar `previewDataImport(raw, DataImportMode.mergeHistory)` para mesclagem de histórico ou `replacePortfolio` para substituição de carteira, exibir `preview.summaryFor(st.privacy)` + `duplicates`/`conflicts`/`policies` e só chamar `commitDataImport(preview, confirmed: true, expectedDigest: preview.contentDigest)` após confirmação do usuário.
- **Configurações (`VCX-005G` / `CNT-014`)**: usar `disclose(context, Disclosure.backup)` / `Disclosure.copyBackup` para backup completo versionado e `previewDataImport(raw, DataImportMode.restoreBackup)` + `commitDataImport` para restauração (com compatibilidade para snapshots legados v1/v2).
- **Compatibilidade e rollback**: `importJson`, `exportJson`, `restoreInitial`, `Disclosure.snapshot` e `Disclosure.copy` foram preservados intactos. Para rollback, basta reverter os commits da PR; nenhuma chave nova de armazenamento foi criada.

### Validação

- Flutter 3.50.3, Dart 3.14.3.
- `dart format --output=none --set-exit-if-changed lib test`: 0 diferenças.
- `flutter analyze`: sem apontamentos.
- `flutter test`: 270 testes aprovados (incluindo `test/integration_contracts/lifecycle/lifecycle_test.dart`, `preferences_test.dart`, `transactions_test.dart`, `privacy_test.dart` e `history_test.dart`).
- `worker` (`npm test`): 10/10 aprovados; `python3 tool/fetch_fii_extract.py --self-test`: `self-test ok`.
- `OPENSPEC_TELEMETRY=0 npx --yes @fission-ai/openspec validate --all --strict`: 10/10 aprovados.
- `bash tool/build_web_release.sh`: concluído com sucesso (`cnt-gallery-dev-only` ausente em `build/web/main.dart.js`).
- **Limitação local**: ambiente sem Android SDK; conferir a etapa `Android DEV APK` no workflow `Build and Validate` da PR.


