# Publicação e hospedagem do Comprei no Topo

## Problema

O aplicativo já possui builds Flutter para Web e Android e um Cloudflare Worker opcional, mas ainda não há um fluxo único, reproduzível e protegido por validações para publicar cada artefato. O PR #6 propõe Vercel para a Web, enquanto o ecossistema operacional já utilizado no AIS inclui GitHub Actions e Render. O PR #8 também contém um workflow do Worker, mas a publicação precisa estar condicionada a testes efetivos e falhar explicitamente quando secrets estiverem ausentes.

## Resultado esperado

Estabelecer GitHub Actions como orquestrador de validação e publicação, Render como hospedagem da versão Web estática e Cloudflare como runtime independente do Worker. Android terá uma trilha DEV instalável e atualizável, distribuição inicial de APKs por GitHub Releases e preparação técnica/documental para futura publicação na Google Play.

## Decisões aprovadas

- **Hospedagem Web:** Render Static Site, no workspace já utilizado pelo AIS, mas como serviço independente.
- **Domínio:** hostname aprovado: `compreinotopo.borghi.dev.br`. O usuário confirmou Registro.br como provedor DNS em 2026-12-14. Nameservers, dados de apontamento fornecidos pelo Render e alteração do registro continuam pendentes; nenhuma alteração DNS está autorizada nesta etapa.
- **Orquestração:** GitHub Actions valida os artefatos e controla os gatilhos de publicação.
- **Worker:** Cloudflare permanece independente do Render.
- **Android — applicationId:** produção usa `com.compreinotopo.app`; DEV usa `com.compreinotopo.app.dev` para coexistir no mesmo aparelho.
- **Android — DEV:** chave/keystore estável e separada da chave de produção, para permitir atualizações in-place dos APKs de desenvolvimento. O usuário aprovou essa estratégia em 2026-12-14. Gradle e workflow foram preparados; geração da chave DEV no Windows e configuração dos quatro GitHub Actions secrets ainda dependem de execução pelo mantenedor.
- **Android — produção:** chave definitiva gerada no Windows do mantenedor e armazenada de forma segura fora do repositório, antes da primeira distribuição pública. O material privado e suas senhas nunca devem ser commitados; o pipeline poderá receber os segredos por GitHub Actions Secrets/Environment quando configurado.
- **Android — distribuição inicial:** APKs de produção assinados e versionados serão disponibilizados em GitHub Releases, somente após autorização explícita.
- **Android — evolução Google Play:** preparar a aplicação e o pipeline para gerar Android App Bundles (AAB), configurar assinatura de release de forma segura, manter versionamento compatível e organizar metadados/documentação exigidos pela loja. O usuário informou em 2026-12-13 que ainda não possui conta Google Play Console e que pretende utilizar uma conta de pessoa física/individual. A criação da conta individual e o cadastro do aplicativo ficam como etapas futuras; submissão e publicação dependerão desses pré-requisitos e de aprovação explícita.
- **Carteira nesta fase:** os dados da carteira permanecem locais no dispositivo/navegador. Não haverá backend de carteira, autenticação, analytics, sincronização ou armazenamento remoto de snapshots.
- **Evolução futura:** a arquitetura da carteira local será revisitada posteriormente como mudança de produto/arquitetura própria, com requisitos de privacidade, persistência, migração e recuperação explicitamente discutidos no OpenSpec.
- **Aprovação:** o usuário aprovou a proposta de publicação e hospedagem em 2026-12-13, confirmou o hostname e definiu a estratégia Android (GitHub Releases primeiro, preparação para Google Play), o applicationId e a estratégia de assinatura. Em 2026-12-14, confirmou Registro.br, Windows para geração da chave permanente e aprovou uma chave DEV estável separada da chave de produção. A aprovação não autoriza merge de PRs, deploy/publicação em produção ou lojas, alteração DNS, criação de secrets de produção ou geração automatizada da chave permanente; essas ações continuam sujeitas às autorizações explícitas já estabelecidas.

## Objetivos

- Validar em Pull Requests: Flutter analyze, Flutter tests, build Web, build APK DEV, build APK de validação, build AAB, testes do Worker e self-test do extrator CVM.
- Gerar artefato Android DEV instalável, com applicationId distinto, e permitir assinatura estável por keystore dedicado.
- Publicar o site Flutter Web no Render somente após a validação completa e acionamento manual explícito em `workflow_dispatch` na branch principal, com confirmação booleana `deploy_web=true` e deploy hook guardado em GitHub Actions Secrets.
- Manter o Render Static Site sem auto-deploy direto do Git, para que a publicação dependa do resultado do workflow.
- Publicar o Cloudflare Worker somente após testes do Worker e validação do extrator, por acionamento manual explícito em `workflow_dispatch` na branch principal com confirmação booleana `deploy_worker=true`; ausência de secrets deve falhar explicitamente.
- Gerar APKs de produção assinados por ABI, checksums e vínculo ao commit/tag somente após autorização explícita.
- Configurar Gradle para aceitar keystore local ignorado pelo Git ou variáveis de ambiente e exigir assinatura válida em todo build `release`, sem fallback para a chave debug.
- Validar builds APK e AAB de release em CI com chave temporária descartável, sem usar a chave permanente nem publicar releases.
- Documentar geração local das chaves DEV e de produção, backup, armazenamento seguro e futura configuração de GitHub Actions Secrets/Environment.
- Gerar AAB validado em CI e manter configuração compatível com futura adoção do Play App Signing.
- Preparar inventário de metadados da Google Play, sem enviar publicação à loja nesta fase.
- Fixar e documentar a versão do Flutter usada nos builds locais e remotos.
- Preservar a separação entre desenvolvimento e produção e registrar URLs, ambientes, critérios de rollback e responsáveis operacionais sem registrar segredos.

## Não objetivos

- Não criar backend para a carteira, autenticação, analytics, sincronização ou armazenamento remoto de snapshots nesta fase.
- Não enviar snapshots, posições, transações, saldos, CNPJs ou outros dados pessoais/financeiros para GitHub Actions, Render ou Cloudflare.
- Não usar o serviço de produção do AIS nem compartilhar seu banco, variáveis, domínio ou runtime.
- Não fazer deploy em produção durante a implementação ou validação sem autorização explícita.
- Não submeter ou publicar o aplicativo na Google Play nesta etapa.
- Não criar, enviar ou publicar GitHub Releases durante esta atualização da proposta.
- Não adotar Vercel como destino final.

## Arquitetura e fluxo propostos

1. **Web DEV:** Render Static Site independente no workspace do AIS, conectado ao repositório `brunoborghi/comprei-no-topo`, branch de implementação durante a validação, build `bash tool/build_web_release.sh`, publish path `build/web`, auto-deploy desabilitado. O hostname `compreinotopo.borghi.dev.br` será configurado após validação e aprovação DNS.
2. **Worker:** Cloudflare permanece independente do Render. Deploy somente por acionamento manual em `workflow_dispatch` na branch `main` com `deploy_worker=true`, sempre depois de testes. Push em `main` não publica automaticamente. Secrets ficam exclusivamente no GitHub Actions.
3. **Android DEV:** build debug com `applicationId` `com.compreinotopo.app.dev`, APKs por ABI e assinatura por keystore DEV estável quando configurada. O artefato `android-dev` é mantido por 30 dias. Se os secrets DEV não estiverem configurados, o CI usa debug key efêmera e o APK não tem garantia de atualização in-place entre execuções.
4. **Android / GitHub Releases:** tags versionadas geram APKs assinados por ABI, checksums e notas de release com commit de origem, somente após autorização explícita e definição da chave final.
5. **Android / Google Play readiness:** CI também gera AAB; signing config, versionamento, metadados e documentação de privacidade são preparados. Publicação na loja fica desabilitada até a conta, cadastro, trilha e autorização serem confirmados.
6. **Ambientes:** validar primeiro em ambiente DEV, sem apontar `workerUrl` no snapshot demo nem habilitar integração automaticamente. Produção só após aprovação explícita.

## Critérios de sucesso

- Um PR sem sucesso em qualquer check não publica Web nem Worker.
- O ambiente Web DEV tem URL própria e não compartilha runtime, banco ou segredos do AIS.
- O APK DEV usa applicationId `com.compreinotopo.app.dev`, pode coexistir com produção e, com a chave DEV estável configurada, atualiza a instalação existente.
- A chave DEV nunca é usada para builds de produção.
- A publicação do Worker exige `workflow_dispatch` em `main` com `deploy_worker=true` e falha de forma visível se faltar qualquer segredo ou se os testes/extrator falharem.
- Uma tag `vX.Y.Z` gera APKs de produção assinados por ABI, checksums e uma GitHub Release rastreável, somente após autorização.
- A chave permanente de produção será gerada e armazenada fora do repositório antes da primeira distribuição pública, com acesso restrito, backup/recuperação documentados e sem exposição em logs.
- CI gera um AAB válido e reproduzível sem expor material de assinatura.
- A configuração e os materiais necessários para avançar à Google Play ficam documentados; nenhuma publicação na loja ocorre sem aprovação explícita.
- A versão Web continua funcional offline e não exige conta nem transmite a carteira.
- É possível identificar o commit que está publicado em cada destino e reverter para um commit/release anterior.
