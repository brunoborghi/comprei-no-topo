# CNT-004 — Ownership para execução paralela
Proposta operacional aprovada para preparação; confirmar conflitos reais no checkout.
Exclusivos: lib/logos.dart, lib/design_system/cnt_asset_logo.dart, assets/logos/, manifesto específico de logos, tool/fetch_logos.py (se necessário), testes específicos e cnt-004*.md.
Compartilhados: lib/issuer_map.dart, assets/issuer_map.json, pubspec.yaml, lib/main_gallery.dart, tasks.md e deltas OpenSpec. Alterações mínimas, coordenadas, sem sobrescrever outras threads.
Evitar: lib/state.dart, lib/models.dart, rotas, shell (CNT-005), preferências, exportações e Privacy Guard (CNT-006), workflows comuns. Não alterar fórmulas, persistência ou schema.
Contratos: resolução recebe identidade pública disponível; não recebe posição, quantidade ou preço. Preservar API legada enquanto migra consumidores. CNT-005 controla shell; CNT-006 controla política de apresentação; não duplicar essas responsabilidades.
Git: branch codex/cnt-004-asset-identity, worktree exclusiva, sem force push. Verificar branches concorrentes, registrar baseline, coordenar mudanças compartilhadas antes de editar, rebase controlado sem perder trabalho. PR independente; integração somente autorizada.
