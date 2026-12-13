# Publicação e hospedagem do Comprei no Topo

## Problema

O aplicativo já possui builds Flutter para Web e Android e um Cloudflare Worker opcional, mas ainda não há um fluxo único, reproduzível e protegido por validações para publicar cada artefato. O PR #6 propõe Vercel para a Web, enquanto o ecossistema operacional já utilizado no AIS inclui GitHub Actions e Render. O PR #8 também contém um workflow do Worker, mas a publicação não está condicionada a uma suíte de testes e o job pode terminar sem publicar quando faltam secrets.

## Resultado esperado

Estabelecer GitHub Actions como orquestrador de validação e publicação, Render como hospedagem da versão Web estática e Cloudflare como runtime do Worker. A publicação Android será distribuída como artefato versionado de release, sem enviar dados da carteira.

## Objetivos

- Validar em Pull Requests: Flutter analyze, Flutter tests, build Web, build APK, testes do Worker e self-test do extrator CVM.
- Publicar o site Flutter Web no Render somente após a validação da branch principal, usando um deploy hook guardado em GitHub Actions Secrets.
- Manter o Render Static Site sem auto-deploy direto do Git, para que a publicação dependa do resultado do workflow.
- Publicar o Cloudflare Worker somente após testes do Worker e validação do extrator; ausência de secrets deve falhar explicitamente, nunca aparentar sucesso.
- Gerar APKs por ABI em releases versionadas do GitHub, com artefatos rastreáveis ao commit/tag.
- Fixar e documentar a versão do Flutter usada nos builds locais e remotos.
- Preservar a separação entre desenvolvimento e produção e registrar URLs, ambientes, critérios de rollback e responsáveis operacionais sem registrar segredos.

## Não objetivos

- Não criar backend para a carteira, autenticação, analytics, sincronização ou armazenamento remoto de snapshots.
- Não enviar snapshots, posições, transações, saldos, CNPJs ou outros dados pessoais/financeiros para GitHub Actions, Render ou Cloudflare.
- Não usar o serviço de produção do AIS nem compartilhar seu banco, variáveis, domínio ou runtime.
- Não fazer deploy em produção durante a implementação ou validação do change.
- Não automatizar publicação Android em lojas nesta etapa.
- Não adotar Vercel como destino final se Render for aprovado.

## Decisões propostas

1. **Web:** Render Static Site no workspace já utilizado pelo AIS, conectado ao repositório 'brunoborghi/comprei-no-topo', branch 'main', build 'bash tool/build_web_release.sh', publish path 'build/web', auto-deploy desabilitado. GitHub Actions dispara o deploy via deploy hook após todos os checks passarem.
2. **Worker:** Cloudflare permanece independente do Render. Deploy apenas no push em 'main' ou acionamento manual, sempre depois de testes. Secrets ficam exclusivamente no GitHub Actions.
3. **Android:** builds por ABI anexados a GitHub Releases criadas por tags 'v*'; PRs apenas validam e disponibilizam artefatos de CI.
4. **Ambientes:** validar primeiro em preview/ambiente de homologação, sem apontar 'workerUrl' no snapshot demo nem habilitar integração automaticamente. Produção só após aprovação explícita.

## Critérios de sucesso

- Um PR sem sucesso em qualquer check não publica Web nem Worker.
- Um push aprovado em 'main' pode disparar a publicação Web no Render sem intervenção manual, usando um segredo de deploy hook.
- A publicação do Worker falha de forma visível se faltar qualquer segredo ou se os testes/extrator falharem.
- Uma tag 'vX.Y.Z' gera APKs por ABI e uma release com artefatos associados ao commit.
- A versão Web continua funcional offline e não exige conta nem transmite a carteira.
- É possível identificar o commit que está publicado em cada destino e reverter para um commit/release anterior.
