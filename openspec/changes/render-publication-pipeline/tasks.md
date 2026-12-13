# Tasks

## Discovery / aprovação

- [x] Aprovar o escopo, os destinos e os critérios de publicação descritos em proposal.md (aprovado pelo usuário em 2026-12-13).
- [x] Confirmar o hostname do subdomínio: `compreinotopo.borghi.dev.br` (confirmado em 2026-12-13).
- [x] Definir distribuição Android: GitHub Releases como canal inicial e preparação paralela para Google Play (confirmado em 2026-12-13).
- [ ] Confirmar o provedor DNS e obter acesso/instruções necessárias antes de configurar o registro do domínio.
- [x] Confirmar situação e modalidade da conta Google Play Console: ainda não possui conta; pretende criar conta individual/pessoa física (informado em 2026-12-13).
- [ ] Planejar criação de conta individual Google Play Console e verificar requisitos, verificação de identidade, testes obrigatórios e custos vigentes antes de iniciar cadastro.
- [ ] Confirmar identidade do app (applicationId/package name) e se já existe cadastro reservado; não criar cadastro na loja nesta fase.

## Implementação

- [ ] Consolidar PR #6 e PR #8 sem perder alterações já aprovadas; resolver a divergência das branches e manter commits auditáveis.
- [ ] Fixar a versão do Flutter e garantir build Web reproduzível, com verificação de integridade do SDK baixado.
- [ ] Consolidar GitHub Actions para PR validation: analyze, tests, Web build, APK build, AAB build, Worker tests e self-test CVM.
- [ ] Definir identidade Android estável (applicationId/package name), versionCode e versionName; verificar o estado atual antes de alterar.
- [ ] Preparar assinatura Android de release: keystore fora do Git, segredos em GitHub Actions Environment/Secrets, validação de configuração e instruções seguras de backup/rotação.
- [ ] Gerar APKs assinados por ABI, checksums SHA-256 e GitHub Release em tags `v*`.
- [ ] Gerar AAB em CI e validar o artefato; não publicar na Google Play nesta fase.
- [ ] Preparar checklist de Google Play: Play App Signing, ficha da loja, ícones, screenshots, descrição, classificação de conteúdo, política de privacidade, Data safety e trilha de testes.
- [ ] Confirmar conta Play Console, identidade do app e requisitos aplicáveis antes de habilitar qualquer integração de publicação na loja.
- [ ] Configurar Render Static Site independente no workspace do AIS, com auto-deploy desligado e publish path `build/web`.
- [ ] Configurar `compreinotopo.borghi.dev.br` como domínio customizado no Render após confirmar o provedor DNS e concluir o apontamento.
- [ ] Configurar secret `RENDER_DEPLOY_HOOK_URL` e etapa de deploy Web condicionada ao sucesso de todos os checks.
- [ ] Separar deploy do Worker do pipeline Web, com secrets Cloudflare e falha explícita quando ausentes.
- [ ] Documentar setup de secrets, ambientes, observabilidade, rollback e publicação manual.
- [ ] Validar em ambiente não produtivo; obter autorização antes de qualquer deploy de produção ou publicação na loja.
