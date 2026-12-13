# Tasks

## Discovery / aprovação

- [x] Aprovar o escopo, os destinos e os critérios de publicação descritos em proposal.md (aprovado pelo usuário em 2026-12-13).
- [x] Confirmar o hostname do subdomínio: `compreinotopo.borghi.dev.br` (confirmado em 2026-12-13).
- [ ] Confirmar o provedor DNS e obter acesso/instruções necessárias antes de configurar o registro do domínio.
- [ ] Confirmar a política de distribuição Android: GitHub Releases/APKs diretos nesta fase ou preparação para Google Play.

## Implementação

- [ ] Consolidar PR #6 e PR #8 sem perder alterações já aprovadas; resolver a divergência das branches e manter commits auditáveis.
- [ ] Fixar a versão do Flutter e garantir build Web reproduzível, com verificação de integridade do SDK baixado.
- [ ] Consolidar GitHub Actions para PR validation: analyze, tests, Web build, APK build, Worker tests e self-test CVM.
- [ ] Configurar Render Static Site independente no workspace do AIS, com auto-deploy desligado e publish path `build/web`.
- [ ] Configurar `compreinotopo.borghi.dev.br` como domínio customizado no Render após confirmar o provedor DNS e concluir o apontamento.
- [ ] Configurar secret `RENDER_DEPLOY_HOOK_URL` e etapa de deploy Web condicionada ao sucesso de todos os checks.
- [ ] Separar deploy do Worker do pipeline Web, com secrets Cloudflare e falha explícita quando ausentes.
- [ ] Criar workflow de release Android acionado por tags `v*`, conforme política aprovada.
- [ ] Documentar setup de secrets, ambientes, observabilidade, rollback e publicação manual.
- [ ] Validar em ambiente não produtivo; obter autorização antes de qualquer deploy de produção.
