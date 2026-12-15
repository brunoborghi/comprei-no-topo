# CNT-004 — Readiness | 2026-12-15
Status: GO para implementação. Mantenedor confirmou conclusão das validações restantes e autorizou preparação da branch em 15/12/2026. Esta confirmação não substitui logs individuais nem certifica licenças de terceiros.
## Evidências verificadas
- CNT-003 integrado: cnt-003.md e pubspec.yaml na main; 18 testes de fundação e 10 itens OpenSpec válidos conforme relatório.
- PR #12 merged: https://github.com/brunoborghi/comprei-no-topo/pull/12 ; merge 5231465fe72d23b611ad6a8cc4f7fa0155c305a9a9e0bfab1d9eeb7b2c10e34b.
- CI success: https://github.com/brunoborghi/comprei-no-topo/actions/runs/49499873013 e https://github.com/brunoborghi/comprei-no-topo/actions/runs/49499872977.
- CNT-003 é dependência direta; CNT-002 não é dependência formal. ADR gráfico não faz parte deste pacote.
- CNT-001 possui pendências históricas em tasks.md e cnt-001-revisao.md; mantenedor informou conclusão. Não marcar evidências individuais sem respectivos registros.
## Auditoria estática
lib/logos.dart contém mapa de 37 entradas, AssetLogo e Monogram. logoKeyFor associa toda renda_fixa a NUBANK e toda cripto desconhecida a BTC; normaliza caixa mas não espaços, nem mercado. CntAssetLogo é wrapper. issuer_map.json tem 11 registros de ticker e catálogo local em lib/issuer_map.dart. pubspec.yaml já inclui assets/logos/, issuer_map e flutter_svg. tool/fetch_logos.py usa Brapi/FMP/Parqet, lê snapshot demo e grava procedência temporária; não executar automaticamente.
## Limites
Não houve execução local de Flutter nesta auditoria. Inventário físico, licença por arquivo, consumidores completos e SHA exato da base devem ser conferidos no checkout. Não repetir auditoria histórica sem divergência. GO não significa pacote implementado ou homologado.
