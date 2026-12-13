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
| `OPTIONS` nos dois caminhos | 204 com os headers de CORS | |

POST, PUT e qualquer outro caminho: 405, sem ida à origem. Query com `cnpj` em `/v1/ipe`: 400. Redirect que saia da allowlist: o Worker não segue.

Allowlist de origem:

- `dados.cvm.gov.br`
- `news.google.com`
- `feeds.finance.yahoo.com`

Fora dela, nada. Em especial: `query1.finance.yahoo.com`, `rad.cvm.gov.br`, `fnet.bmfbovespa.com.br`, allorigins, e qualquer host que o cliente tente passar num parâmetro. PDF continua sendo navegação do usuário, não subrequest do Worker.

CORS da resposta: `Access-Control-Allow-Origin: *`, `Access-Control-Allow-Headers: Authorization`, `Access-Control-Allow-Methods: GET, OPTIONS`. Sem cookie e sem `Allow-Credentials`.

Cache:

- ZIP do IPE: chave = URL de origem. TTL 12 h, alinhado ao TTL que o app já usa. A resposta filtrada não existe, então não há cache por carteira.
- RSS: chave = URL de origem do Google (um ticker). TTL 60 min. `Cache-Control: private` não é obrigatório nesse caso porque a consulta é um ticker público, igual ao Android já faz direto. Um pedido com vários tickers nem chega a existir.
- O app guarda o `ETag` do ZIP e manda `If-None-Match`. 304 mantém o lote `cvm-ipe` e o status diz que o IPE não mudou. O botão de atualizar continua ignorando o TTL de 12 h do app; o condicional só evita baixar o mesmo ZIP de novo.

Limite, por IP, no Worker: 30 pedidos a cada 10 minutos; no máximo 8 ZIP de IPE por hora. 429 com `{ "error": "rate_limit" }`. O app mostra status literal e mantém o cache. Não tenta de novo sozinho.

Segredo: `wrangler secret` com o bearer. Não entra no Git. A URL também não entra no Git nem no snapshot de exemplo.

## O que o app faz

Config ganha um card "Dados ao vivo na Web":

- Endereço do Worker (vazio = desligado).
- Token.
- Uma linha literal do estado: desligado, ou a hora da última resposta boa, ou o erro (401, 429, rede, parse).

Salvar valida `https` e recusa URL com credencial embutida. Os dois campos ficam em `settings` do blob local. `exportJson()` não os vê. Importar um snapshot não os limpa: são do aparelho, não da carteira.

Atualizar Eventos:

- URL vazia na Web: o comportamento de hoje, frase literal de CORS, sem pedido a intermediário.
- URL preenchida: IPE via `/v1/ipe`, notícias via `/v1/news`, uma por ticker, oito maiores por valor em reais na primeira leva, concorrência 3, botão para o resto. As classes elegíveis continuam `acoes_br`, `fiis`, `bdrs`, `stocks_eua`.
- Android com URL vazia: direto na CVM e no RSS, como hoje.
- Android com URL preenchida: tenta o Worker. Se a rede do Worker falhar, cai no caminho direto. A Web não tem esse caminho direto.
- Abrir a interface não dispara busca. O change `android-event-notifications` pode acrescentar um trabalho agendado; esse trabalho não é "abrir o app". Os dois textos se somam na hora de arquivar.

Cripto: posição em `cripto` não entra na lista, nem no modo direto nem no Worker. É a confirmação do que a spec já manda. BTC no topo do patrimônio continua de fora.

Falha no meio do lote: cache anterior fica, eventos `snapshot` ficam, status literal ("N tickers ficaram de fora" ou a falha do Worker). Demo sem cache continua no fixture.

## Código que a implementação cria

- `worker/` com o script, `wrangler.toml` sem o token, e um README curto de deploy (`npx wrangler deploy` na conta do Bruno). Sem domínio obrigatório: a `workers.dev` que a Cloudflare entrega basta.
- Cliente em `lib/` que só entra no PR de código. Dependência nova: nenhuma, o `http` já está no app.
- Teste do cliente com servidor falso: URL vazia não chama; `/v1/ipe` não leva `cnpj`; ticker de cripto não é pedido; 401 e 429 mantêm a lista.

O extrato de FII do change `fii-documents` pode ser um asset estático do mesmo Worker (`GET /v1/fii-extract`, sem ticker e sem CNPJ). Este change não implementa esse arquivo. Só não ocupa o caminho.

## Privacidade

O Worker vê: o ano do IPE, e um ticker (mais o nome curto, se houver) por pedido de notícia. Já é o que o Android mostra ao Google hoje, num gesto explícito. O Worker não vê quantidade, preço, meta, provento, lançamento nem o JSON do snapshot. Logpush e trace que gravem query ou header ficam desligados. O token no header ainda apareceria num log de header; por isso o log fica desligado, não "mascarado no olho".

## Convívio com os changes irmãos

- `fii-documents` acrescenta documento de FII e o extrato público. Não muda o allowlist de RSS nem o fluxo de cotação.
- `android-event-notifications` pode buscar documento com o app fechado. Não usa este Worker como remetente de push.
- `empty-state-humor` não reescreve a frase de CORS nem o status de 401/429.

## Perguntas abertas para o Bruno

### 1. Onde mora o Worker e quem publica?

O app só funciona ao vivo na Web depois que existe uma URL https na sua conta. A escolha muda o lugar do código e quem roda o deploy.

- **A — Recomendado.** O código entra em `worker/` neste repositório. Você roda `npx wrangler deploy` na sua conta Cloudflare (plano gratuito) e cola a URL `workers.dev` em Config.
- **B.** O repositório só documenta o contrato HTTP. O script vive fora do Git.
- **C.** Um workflow de GitHub Actions faz o deploy a cada merge, com um token da Cloudflare guardado no repositório.

**Recomendação:** A. O contrato e o script ficam revisáveis no mesmo PR de código, e a conta continua sendo a sua. C coloca um segredo de deploy no GitHub antes de você ter decidido a conta.

### 2. Como o Worker sabe que o pedido é seu?

Sem uma trava, qualquer pessoa que descubra a URL usa a sua cota gratuita e o Worker vira um proxy aberto da allowlist.

- **A — Recomendado.** Bearer token. Você grava o segredo no Worker (`wrangler secret`) e o mesmo valor no campo de Config, no aparelho. Os dois ficam fora do Git e fora do JSON exportado.
- **B.** A URL longa e secreta basta. Quem tem a URL usa o Worker.
- **C.** Sem segredo. O Worker só responde à origem do site publicado, e qualquer visitante dessa origem usa a sua cota.

**Recomendação:** A. O token não é dado financeiro, e impede que a URL sozinha vire proxy público. B depende de a URL nunca aparecer num log ou num print. C entrega a cota a quem abrir o site.

### 3. O ZIP do IPE é filtrado onde, no plano gratuito?

O Workers Free corta a invocação em 10 ms de CPU. Ler o CSV de ~18 MB não cabe. O plano pago (a partir de US$ 5 por mês) cabe.

- **A — Recomendado.** O Worker só repassa o ZIP, com CORS, cache e ETag. O app filtra pelo `issuer_map`, como o Android já faz. O pedido não leva CNPJ.
- **B.** Você assina o plano pago e o Worker devolve JSON já filtrado por uma lista de CNPJ.
- **C.** A Web não baixa o IPE. Continua na demo e no cache, e o Worker só serve notícia.

**Recomendação:** A. Mantém o plano gratuito e ainda tira o CNPJ do pedido. B só vale se o parse no celular ou no navegador for inaceitável; o ZIP tem 2 MB, o mesmo tamanho que o Android já baixa.

### 4. O mesmo Worker também libera cotação na Web?

Hoje a cotação bloqueada na Web explica o CORS do Yahoo e mantém o preço do snapshot.

- **A — Recomendado.** Não. Allowlist sem `query1.finance.yahoo.com`. A frase de cotação bloqueada permanece literal.
- **B.** Sim. O Worker também repassa a cotação do Yahoo, um símbolo por pedido, sem enviar a carteira inteira.
- **C.** Sim, mas só o câmbio `BRL=X`, não os tickers.

**Recomendação:** A. Este change é IPE e RSS. Cotação é outro fluxo, outro host, e a spec de benchmarks já cobre o bloqueio. Misturar agora aumenta a allowlist sem um sim específico para preço ao vivo no navegador.

### 5. URL e token acompanham o backup da carteira?

Eles identificam o seu Worker. Não são posição nem preço.

- **A — Recomendado.** Ficam nas configurações locais do aparelho, ao lado do tema. Exportar, importar ou restaurar a demo não os copia e não os apaga.
- **B.** Entram no snapshot exportado, para o outro aparelho já abrir com o Worker configurado.
- **C.** Entram no snapshot, mas o token fica de fora e só a URL viaja.

**Recomendação:** A. O backup é a carteira. Levar o token no JSON facilita vazar o segredo num arquivo `comprei-no-topo-*.json`. Configurar de novo no segundo aparelho é um campo a mais.
