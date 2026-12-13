# Tasks

## Discovery / aprovação

- [ ] Aprovar o escopo, os destinos e os critérios de publicação descritos em proposal.md.
- [ ] Confirmar o nome/subdomínio do Render Static Site e se haverá domínio personalizado.
- [ ] Confirmar a política de publicação Android por tags e a convenção de versionamento.

## Implementação após aprovação

- [ ] Fixar a versão do Flutter e criar um script de build Web reproduzível, com verificação de integridade do SDK baixado.
- [ ] Consolidar GitHub Actions para PR validation: analyze, tests, Web build, APK build, Worker tests e self-test CVM.
- [ ] Configurar Render Static Site com auto-deploy desligado e publish path build/web.
- [ ] Configurar secret RENDER_DEPLOY_HOOK_URL e etapa de deploy Web condicionada ao sucesso de todos os checks.
- [ ] Separar deploy do Worker do pipeline Web, com secrets Cloudflare e falha explícita quando ausentes.
- [ ] Criar workflow de release Android acionado por tags v* e anexar APKs por ABI.
- [ ] Documentar setup de secrets, ambientes, observabilidade, rollback e publicação manual.
- [ ] Validar em ambiente não produtivo; obter autorização antes de qualquer deploy de produção.
