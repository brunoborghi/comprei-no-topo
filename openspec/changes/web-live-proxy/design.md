# Desenho

Como a Web passa a ver IPE e RSS sem receber a carteira, e o que o plano gratuito da Cloudflare aguenta. Medições em 13/12/2026. Não são contrato eterno da CVM nem do Google: a implementação trata mudança de coluna como falha de parse, do mesmo jeito que o IPE já faz.

## O que já existe

`FeedStore` em `lib/feed.dart` baixa `ipe_cia_aberta_<ano>.zip` e o RSS no gesto de atualizar. No Android o `http` manda user-agent de navegador. Na Web, a frase pronta é "Navegador bloqueou a CVM e o RSS (CORS) — no app Android funciona. A agenda local continua." Cotações usam outra frase, em `lib/state.dart`: "Navegador bloqueou o Yahoo Finance (CORS) — no app Android funciona". As duas ficam literais. O change `empty-state-humor` não reescreve status de erro.

Hosts de hoje:

| Uso | URL | CORS em 13/12/2026 |
| --- | --- | --- |
| IPE do ano | `https://dados.cvm.gov.br/dados/CIA_ABERTA/DOC/IPE/DADOS/ipe_cia_aberta_AAAA.zip` | sem `Access-Control-Allow-Origin`. ZIP de 2026 com 2.048.407 bytes, `Last-Modified` na manhã de 13/12 |
| Google Notícias | `https://news.google.com/rss/search?q=…&hl=pt-BR&gl=BR&ceid=BR:pt-419` | `Cross-Origin-Resource-Policy: same-site`, sem ACAO. GET 200 |
| Yahoo headline | `https://feeds.finance.yahoo.com/rss/2.0/headline?s=…` | GET 403 a partir deste ambiente, com user-agent de navegador. Continua como reserva; 403 não apaga manchete que o Google já trouxe |

O CSV dentro do ZIP do IPE tem cerca de 18 MB. O app já faz esse parse fora da isolate de UI.

Config persiste tema, câmbio e hora das cotações no blob local (`settings` ao lado do snapshot), não em `Snapshot.toJson()`. URL e token entram nesse blob. Importar ou exportar a carteira não os carrega e não os apaga.

## Plano gratuito e os 10 ms

A documentação de limites da Cloudflare, lida em 13/12/2026, dá ao Workers Free 100.000 pedidos por dia e **10 ms de CPU por invocação**. Esperar a rede não conta; parse conta. Varrer o CSV de 18 MB, ou o de 39 MB dos fundos, estoura esse teto (erro 1102). O plano pago (mínimo de US$ 5 por mês) sobe o teto para 30 s. Bruno pediu Worker gratuito. Então o Worker deste change **não interpreta** o ZIP do IPE. Ele só o repassa, com CORS, cache e allowlist. Quem filtra CNPJ é o app, com o `issuer_map` que já existe. O pedido do IPE não leva CNPJ: não precisa.

Notícia é XML pequeno. Essa, o Worker pode ler e devolver JSON dentro dos 10 ms.

## Contrato HTTP

Base: a URL que o Bruno colou, sem barra final. Só `https`. Sem usuário na URL, sem IP literal. O app acrescenta o caminho.

Todo GET manda `Authorization: Bearer <token>`. O token não vai na query. Sem o header, o Worker responde 401.

| Pedido | O que o Worker faz | O que não aceita |
| --- | --- | --- |
| `GET /v1/ipe?year=2026` | Busca o ZIP em `dados.cvm.gov.br`, guarda na Cache API pela URL de origem (até 12 h) e devolve os bytes com `Content-Type: application/zip` e ACAO | `cnpj`, `ticker`, corpo, outro host |
| `GET /v1/news?ticker=PETR4&name=Petrobras` | Monta a busca do Google já usada hoje (`hl=pt-BR&gl=BR&ceid=BR:pt-419`), faz o parse do XML e devolve `{ "items": [{ "title", "summary", "url", "publishedAt", "source" }] }`. Se o Google vier vazio, tenta o RSS do Yahoo uma vez. 403 do Yahoo devolve a lista do Google, mesmo vazia | mais de um ticker, corpo JSON, snapshot |
| `GET /v1/quote?symbol=PETR4.SA` | Busca `https://query1.finance.yahoo.com/v8/finance/chart/{symbol}?range=1d&interval=15m` e, se não for 200, o mesmo caminho em `query2`. Devolve o JSON do Yahoo, sem exigir parse no Worker. Um símbolo por pedido. O símbolo aceito é um token (`PETR4.SA`, `BRK-B`, `BTC-BRL`, `BRL=X`), sem vírgula, barra ou espaço | lista de símbolos, URL livre, corpo |
| `OPTIONS` nos dois caminhos | 204 com os headers de CORS | |

POST, PUT e qualquer outro caminho: 405, sem ida à origem. Query com `cnpj` em `/v1/ipe`: 400. Redirect que saia da allowlist: o Worker não segue.

Allowlist de origem:

- `dados.cvm.gov.br`
- `news.google.com`
- `feeds.finance.yahoo.com`
- `query1.finance.yahoo.com`
- `query2.finance.yahoo.com`

Fora dela, nada. Em especial: `rad.cvm.gov.br`, `fnet.bmfbovespa.com.br`, allorigins, e qualquer host que o cliente tente passar num parâmetro. PDF continua sendo navegação do usuário, não subrequest do Worker.

CORS da resposta: `Access-Control-Allow-Origin: *`, `Access-Control-Allow-Headers: Authorization`, `Access-Control-Allow-Methods: GET, OPTIONS`. Sem cookie e sem `Allow-Credentials`.

Cache:

- ZIP do IPE: chave = URL de origem. TTL 12 h, alinhado ao TTL que o app já usa. A resposta filtrada não existe, então não há cache por carteira.
- RSS: chave = URL de origem do Google (um ticker). TTL 60 min.
- Cotação: chave = símbolo. TTL 15 min, o mesmo atraso que Config já mostra ("Yahoo Finance (atraso ~15 min)"). Resposta de erro não entra no cache.
- O app guarda o `ETag` do ZIP e manda `If-None-Match`. 304 mantém o lote `cvm-ipe` e o status diz que o IPE não mudou. O botão de atualizar continua ignorando o TTL de 12 h do app; o condicional só evita baixar o mesmo ZIP de novo.

Limite, por IP, separado para uma atualização inteira caber. A demo pede cerca de 33 cotações (ações BR, FIIs, BDRs, stocks, a cripto que o app já manda como `BTC-BRL`, e `BRL=X`). Renda Fixa, Previdência e Tesouro continuam de fora, como a spec de benchmarks já manda.

| Balde | Teto |
| --- | --- |
| Cotação | 60 a cada 10 minutos |
| Notícia | 30 a cada 10 minutos |
| ZIP do IPE | 8 por hora |

429 com `{ "error": "rate_limit" }`. O app mostra status literal e mantém o cache ou o preço do snapshot. Não tenta de novo sozinho.

O bearer é o segredo `WORKER_AUTH_TOKEN`. Não entra no Git, não entra no snapshot e não entra no log do workflow. A URL do Worker também não entra no Git. Ela entra no snapshot do usuário, no campo `workerUrl`, quando ele a salva em Config. O `assets/initial_snapshot.json` continua sem essa URL.

## Deploy pelo GitHub Actions

Bruno escolheu o workflow, não o `wrangler deploy` manual. O código mora em `worker/`. O nome do script fica fixo no `wrangler.toml`, para a URL `workers.dev` não mudar a cada publicação. Este PR de discovery não adiciona o yaml. O PR de código cria `.github/workflows/worker.yml`, disparado em push na `main` quando `worker/**` muda e também por `workflow_dispatch`.

O workflow roda `npx wrangler deploy` e grava o bearer com `wrangler secret put`, lendo os segredos do GitHub. O log não imprime token, account id nem header `Authorization`.

Segredos do repositório:

| Segredo | Para que serve |
| --- | --- |
| `CLOUDFLARE_API_TOKEN` | API token com permissão de editar Workers Scripts |
| `CLOUDFLARE_ACCOUNT_ID` | Conta em que o script é publicado |
| `WORKER_AUTH_TOKEN` | Bearer que o Worker exige e que o app manda no header |

Setup único, antes do primeiro deploy:

1. Abrir a conta Cloudflare no plano gratuito de Workers.
2. Criar um API token com permissão de editar Workers Scripts nessa conta.
3. Copiar o Account ID da conta.
4. No GitHub, em Settings → Secrets and variables → Actions, criar os três segredos. `WORKER_AUTH_TOKEN` é uma string gerada na máquina (`openssl rand -hex 32` serve). Ela não é commitada.
5. Rodar o workflow uma vez à mão (Actions → Run workflow).
6. Copiar a URL `https://<nome>.workers.dev` que o wrangler imprime e colar em Config. Salvar grava `workerUrl` no snapshot.
7. Colar o mesmo `WORKER_AUTH_TOKEN` no campo de token, neste aparelho. Esse campo não entra no backup.

Um aparelho que importa o backup recebe a URL e não recebe o token. Até o token ser colado de novo, o status é literal: falta o token neste aparelho. Os preços e o cache ficam.

## O que o app faz

Config ganha um card "Dados ao vivo na Web":

- Endereço do Worker (vazio = desligado). Gravado em `workerUrl` no snapshot.
- Token. Gravado só nas configurações locais do aparelho.
- Uma linha literal do estado: desligado, falta o token, ou a hora da última resposta boa, ou o erro (401, 429, rede, parse).

Salvar valida `https` e recusa URL com credencial embutida. `exportJson()` inclui `workerUrl` e não inclui o token. Importar um snapshot aplica a URL do arquivo e não apaga o token local. Restaurar a demo troca o snapshot pelo arquivo embarcado, que não tem `workerUrl`, então a URL some; o token local continua.

Atualizar Eventos:

- URL vazia na Web: o comportamento de hoje, frase literal de CORS, sem pedido a intermediário.
- URL preenchida sem token: nenhum pedido sai, status literal.
- URL e token: IPE via `/v1/ipe`, notícias via `/v1/news`, uma por ticker, oito maiores por valor em reais na primeira leva, concorrência 3, botão para o resto. As classes elegíveis continuam `acoes_br`, `fiis`, `bdrs`, `stocks_eua`.
- Android com URL vazia: direto na CVM e no RSS, como hoje.
- Android com URL preenchida: tenta o Worker. Se a rede do Worker falhar, cai no caminho direto. A Web não tem esse caminho direto.
- Abrir a interface não dispara busca.

Cotações na Web:

- URL vazia: a frase literal de CORS do Yahoo, preços do snapshot.
- URL e token: `GET /v1/quote` para cada símbolo que `yahooSymbol` já monta, inclusive `BTC-BRL` e `BRL=X`, concorrência 6 como o laço atual. Renda Fixa, Previdência e Tesouro não são enviados.
- Android continua falando direto com o Yahoo. O proxy existe para o navegador.

Cripto no feed de notícias: fora, no direto e no Worker. Cripto na cotação: continua, porque a spec de benchmarks já manda pedir `BTC-BRL`. São fluxos diferentes.

Falha no meio do lote: cache anterior fica, eventos `snapshot` ficam, preço anterior fica, status literal. Demo sem cache continua no fixture.

## Código que a implementação cria

- `worker/` com o script, `wrangler.toml` sem token e sem account id, e `.github/workflows/worker.yml`.
- Cliente em `lib/` no PR de código. Dependência nova: nenhuma, o `http` já está no app.
- Campo opcional `workerUrl` em `Snapshot.fromJson` / `toJson`. Ausente não quebra o parse.
- Teste do cliente com servidor falso: URL vazia não chama; `/v1/ipe` não leva `cnpj`; ticker de cripto não é pedido no RSS e pode ser pedido na cotação; export traz a URL e não traz o token; 401 e 429 mantêm a lista e o preço.

O extrato de FII do change `fii-documents` pode ser um asset estático do mesmo Worker (`GET /v1/fii-extract`, sem ticker e sem CNPJ). O cadastro de fundos, se aquele change confirmar o arquivo, entra como repasse do ZIP ou do CSV, no mesmo espírito do IPE: sem parse no Worker e sem CNPJ no pedido.

## Privacidade

O Worker vê: o ano do IPE, um ticker por notícia, e um símbolo por cotação. Já é o que o Android mostra ao Google ou ao Yahoo hoje, num gesto explícito. O Worker não vê quantidade, preço de carteira, meta, provento, lançamento nem o JSON do snapshot. A URL no backup não autentica ninguém: sem o token, o Worker responde 401. Logpush e trace que gravem query ou header ficam desligados.

## Convívio com os changes irmãos

- `fii-documents` acrescenta documento de FII, o extrato público e o download do cadastro. O repasse do cadastro usa esta allowlist de `dados.cvm.gov.br`.
- `android-event-notifications` pode buscar documento com o app fechado. Não usa este Worker como remetente de push.
- `empty-state-humor` não reescreve a frase de CORS nem o status de 401/429. O botão de atualizar daquele change é o que dispara o pedido; a falha continua literal.

## Decisões do Bruno

Registradas em 13/12/2026. A spec já está escrita neste caminho.

1. **Hospedagem.** GitHub Actions publica o Worker. Código em `worker/`. Segredos `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID` e `WORKER_AUTH_TOKEN`. O setup único está na seção de deploy.
2. **Autenticação.** Bearer token no header. Sem token na query, no Git e no snapshot.
3. **IPE.** O Worker repassa o ZIP. O app filtra. O pedido não leva CNPJ.
4. **Cotações.** O Worker também repassa a cotação do Yahoo na Web, um símbolo por pedido, com os dois hosts que o app já usa, cache de 15 min e teto de 60 pedidos a cada 10 min. Sem URL, a frase de CORS permanece.
5. **Backup.** `workerUrl` entra no snapshot e no arquivo exportado. O token fica só nas configurações do aparelho. Restaurar a demo apaga a URL, porque o snapshot embarcado não tem uma, e não apaga o token.
