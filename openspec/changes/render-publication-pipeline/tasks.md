# Tasks

## Discovery / aprovação

- [x] Aprovar o escopo, os destinos e os critérios de publicação descritos em proposal.md (aprovado pelo usuário em 2026-12-13).
- [x] Confirmar o hostname do subdomínio: `compreinotopo.borghi.dev.br` (confirmado em 2026-12-13).
- [x] Confirmar o provedor DNS: Registro.br (confirmado pelo usuário em 2026-12-14); conferir nameservers e dados de apontamento antes de qualquer alteração.
- [x] Definir distribuição Android: GitHub Releases como canal inicial e preparação paralela para Google Play (confirmado em 2026-12-13).
- [x] Aprovar o applicationId de produção: `com.compreinotopo.app` (confirmado em 2026-12-13).
- [x] Aprovar assinatura DEV estável e separada da chave de produção, com applicationId DEV distinto para coexistência (confirmado em 2026-12-14).
- [x] Aprovar a estratégia de assinatura de produção: gerar uma chave/keystore de release e armazená-la de forma segura fora do repositório (confirmado em 2026-12-13).
- [x] Definir o ambiente de geração da chave permanente de produção: Windows do mantenedor (confirmado em 2026-12-14).
- [x] Confirmar situação e modalidade da conta Google Play Console: ainda não possui conta; pretende criar conta individual/pessoa física (informado em 2026-12-13).
- [ ] Planejar criação de conta individual Google Play Console e verificar requisitos, verificação de identidade, testes obrigatórios e custos vigentes antes de iniciar cadastro.
- [x] Verificar o applicationId atual de produção: `com.compreinotopo.app`; `MainActivity.kt` já usa o pacote correspondente.

## Implementação

- [ ] Consolidar PR #6 e PR #8 sem perder alterações já aprovadas; resolver a divergência das branches e manter commits auditáveis.
- [x] Fixar a versão do Flutter e garantir build Web reproduzível, com verificação de integridade do SDK baixado.
- [x] Consolidar GitHub Actions para PR validation: analyze, tests, build Web, APK, AAB, Worker tests e self-test CVM (manter revalidação após mudanças).
- [x] Configurar Gradle para assinatura DEV dedicada em `android/dev-key.properties` ou variáveis de ambiente; applicationId DEV recebe o sufixo `.dev`.
- [x] Configurar workflow para gerar APK DEV e publicar artefato `android-dev` com retenção de 30 dias.
- [x] Configurar workflow para consumir os quatro secrets de assinatura DEV quando disponíveis e falhar se apenas parte deles estiver configurada.
- [ ] Gerar a chave DEV no Windows, fazer backup criptografado e cadastrar manualmente os quatro secrets DEV no GitHub para habilitar atualizações in-place entre execuções do CI.
- [x] Confirmar a identidade Android de produção como `com.compreinotopo.app`; manter sem alteração.
- [x] Implementar suporte Gradle a `android/key.properties` e variáveis de ambiente, exigindo assinatura válida em todo build `release`, sem fallback para assinatura debug.
- [ ] Configurar os secrets de assinatura de produção no GitHub Actions Environment/Secrets (aguarda geração local e autorização explícita).
- [x] Configurar CI para gerar APKs e AAB assinados com chave temporária descartável, remover o material ao final e reter artefatos de validação por sete dias.
- [ ] Gerar APKs de produção assinados por ABI, checksums SHA-256 e GitHub Release em tags `v*` (não executar até autorização explícita e definição da chave permanente final).
- [x] Gerar AAB em CI e validar o artefato de validação; não publicar na Google Play nesta fase.
- [ ] Preparar checklist de Google Play: Play App Signing, ficha da loja, ícones, screenshots, descrição, classificação de conteúdo, política de privacidade, Data safety e trilha de testes.
- [ ] Confirmar conta Play Console, identidade do app e requisitos aplicáveis antes de habilitar qualquer integração de publicação na loja.
- [x] Criar Render Static Site independente no workspace do AIS, com auto-deploy desligado e publish path `build/web` (serviço criado em 2026-12-14; build inicial em andamento no momento do registro).
- [ ] Validar o build inicial do Render e o acesso público à URL provisória.
- [ ] Configurar `compreinotopo.borghi.dev.br` como domínio customizado no Render após validar nameservers e obter o destino DNS fornecido pelo Render; nenhuma alteração DNS está autorizada nesta etapa.
- [x] Configurar etapa de deploy Web condicionada ao sucesso de todos os checks e a `workflow_dispatch` na branch `main` com `deploy_web=true`; secret `RENDER_DEPLOY_HOOK_URL` permanece pendente e só será configurado com autorização explícita.
- [x] Separar deploy do Worker do pipeline Web, com secrets Cloudflare e falha explícita quando ausentes; exigir `workflow_dispatch` na branch `main` com `deploy_worker=true` antes de executar deploy em produção.
- [x] Documentar a estratégia de assinatura Android, geração das chaves DEV e de produção no Windows, proteção/backup e configuração futura de secrets em `docs/android-release-signing.md`.
- [ ] Validar em ambiente DEV; obter autorização antes de qualquer deploy de produção ou publicação na loja.
- [ ] Não criar, enviar ou publicar releases durante a atualização desta proposta; aguardar autorização explícita para a primeira release.
