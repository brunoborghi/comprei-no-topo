# Tasks

## Discovery / aprovação

- [x] Aprovar o escopo, os destinos e os critérios de publicação descritos em proposal.md (aprovado pelo usuário em 2026-12-13).
- [x] Confirmar o hostname do subdomínio: `compreinotopo.borghi.dev.br` (confirmado em 2026-12-13).
- [x] Definir distribuição Android: GitHub Releases como canal inicial e preparação paralela para Google Play (confirmado em 2026-12-13).
- [x] Aprovar o applicationId Android: `com.compreinotopo.app` (confirmado em 2026-12-13).
- [x] Aprovar a estratégia de assinatura: gerar uma chave/keystore de release e armazená-la de forma segura fora do repositório (confirmado em 2026-12-13).
- [ ] Confirmar o provedor DNS e obter acesso/instruções necessárias antes de configurar o registro do domínio.
- [x] Confirmar situação e modalidade da conta Google Play Console: ainda não possui conta; pretende criar conta individual/pessoa física (informado em 2026-12-13).
- [ ] Planejar criação de conta individual Google Play Console e verificar requisitos, verificação de identidade, testes obrigatórios e custos vigentes antes de iniciar cadastro.
- [ ] Verificar o applicationId atualmente configurado no projeto e planejar sua adoção como `com.compreinotopo.app`, incluindo impactos de compatibilidade; não alterar sem validar o estado atual.

## Implementação

- [ ] Consolidar PR #6 e PR #8 sem perder alterações já aprovadas; resolver a divergência das branches e manter commits auditáveis.
- [ ] Fixar a versão do Flutter e garantir build Web reproduzível, com verificação de integridade do SDK baixado.
- [ ] Consolidar GitHub Actions para PR validation: analyze, tests, Web build, APK build, AAB build, Worker tests e self-test CVM.
- [ ] Aplicar `com.compreinotopo.app` como applicationId Android após verificar o identificador atual e seus impactos.
- [ ] Gerar a chave/keystore de release em ambiente seguro, fora do repositório; definir acesso restrito, backup/recuperação e procedimento de rotação.
- [ ] Configurar os segredos necessários no GitHub Actions Environment/Secrets sem commitar keystore, senhas ou material privado.
- [ ] Validar assinatura de APK e AAB em CI sem expor material sensível em logs ou artefatos intermediários.
- [ ] Gerar APKs assinados por ABI, checksums SHA-256 e GitHub Release em tags `v*` (não executar até autorização explícita).
- [ ] Gerar AAB em CI e validar o artefato; não publicar na Google Play nesta fase.
- [ ] Preparar checklist de Google Play: Play App Signing, ficha da loja, ícones, screenshots, descrição, classificação de conteúdo, política de privacidade, Data safety e trilha de testes.
- [ ] Confirmar conta Play Console, identidade do app e requisitos aplicáveis antes de habilitar qualquer integração de publicação na loja.
- [ ] Configurar Render Static Site independente no workspace do AIS, com auto-deploy desligado e publish path `build/web`.
- [ ] Configurar `compreinotopo.borghi.dev.br` como domínio customizado no Render após confirmar o provedor DNS e concluir o apontamento.
- [ ] Configurar secret `RENDER_DEPLOY_HOOK_URL` e etapa de deploy Web condicionada ao sucesso de todos os checks.
- [ ] Separar deploy do Worker do pipeline Web, com secrets Cloudflare e falha explícita quando ausentes.
- [ ] Documentar setup de secrets, ambientes, observabilidade, rollback e publicação manual.
- [ ] Validar em ambiente não produtivo; obter autorização antes de qualquer deploy de produção ou publicação na loja.
- [ ] Não criar, enviar ou publicar releases durante a atualização desta proposta; aguardar autorização explícita para a primeira release.
