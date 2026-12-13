# Tarefas

Ordem de implementação, depois que o Bruno aprovar esta proposta. Não misturar com o PR de discovery: aqui não se edita `lib/`, `web/`, `android/`, `pubspec.yaml` nem workflow.

O change `android-event-notifications` pode acrescentar busca agendada. Na hora de fundir as specs, essa busca não apaga a regra de que abrir a interface não busca sozinha.

## 1. Worker

- [ ] Criar `worker/` com `/v1/ipe`, `/v1/news` e `/v1/quote`, allowlist (incluindo `query1` e `query2.finance.yahoo.com`), CORS, Cache API, limites separados e recusa de POST e de query `cnpj` no IPE.
- [ ] Criar `.github/workflows/worker.yml` no PR de código, não neste discovery. Push em `main` quando `worker/**` mudar, e `workflow_dispatch`. Segredos `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID` e `WORKER_AUTH_TOKEN`. O log não imprime segredo.
- [ ] Nome do Worker fixo no `wrangler.toml`. Bearer conferido contra o segredo. Sem token no repositório, na query ou no snapshot.
- [ ] `/v1/ipe` devolve o ZIP sem interpretar o CSV. `/v1/news` devolve JSON de um ticker. `/v1/quote` devolve o JSON de um símbolo, com cache de 15 min. 403 do Yahoo de notícia não apaga item do Google.
- [ ] Teste local do Worker: host fora da allowlist não é buscado; pedido com corpo de snapshot recebe 405 ou 400; símbolo com vírgula é recusado.

## 2. Configuração no app

- [ ] Campo de URL em Config, gravado em `workerUrl` no snapshot. Campo de token só no blob local.
- [ ] Recusar URL que não seja `https` ou que traga usuário e senha.
- [ ] Exportar inclui `workerUrl` preenchida e não inclui o token, eventos nem notícias.
- [ ] Importar aplica a URL do arquivo e não apaga o token. Restaurar a demo limpa `workerUrl` e preserva o token.
- [ ] URL preenchida sem token não dispara pedido e mostra status literal.
- [ ] Teste de round-trip: `workerUrl` sobrevive; o token não aparece no JSON.

## 3. Cliente de atualização

- [ ] Web com URL vazia: frase literal de CORS do feed, zero pedido a intermediário, demo ou cache preservados.
- [ ] Web com URL e token: ZIP via `/v1/ipe`, notícias via `/v1/news`, oito maiores, concorrência 3. Cotações via `/v1/quote`, um símbolo, concorrência 6, inclusive `BTC-BRL` e `BRL=X`.
- [ ] Android continua cotando direto no Yahoo. Notícia de cripto continua de fora.
- [ ] `If-None-Match` no ZIP. 304 mantém o lote `cvm-ipe`.
- [ ] 401, 429, rede e parse ruim mantêm o cache e usam status literal.
- [ ] Android com URL vazia continua direto na CVM e no RSS. Com URL, tenta o Worker e cai no direto se o Worker falhar.
- [ ] Abrir a interface não dispara busca.
- [ ] Teste: cripto com o maior valor não aparece na lista de pedidos; pedido de IPE não contém `cnpj` nem `positions`.

## 4. Verificação

- [ ] `flutter analyze` e `flutter test` limpos, inclusive o teste da demo.
- [ ] Na Web, sem URL, a atualização explica o CORS e a agenda de exemplo continua. Com URL de um Worker de teste, um fato relevante de fixture entra na agenda.
- [ ] Sem URL, a frase de cotação bloqueada do Yahoo permanece. Com URL e token, uma cotação de fixture atualiza o preço.
- [ ] Confirmar que exportar JSON inclui `workerUrl` e não inclui o feed nem o token.
