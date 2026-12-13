# Desenho

Como o calendário e o feed entram no app que já existe, de onde vêm os dados sem assinatura, e o que fica para o Bruno decidir. Medições de rede abaixo foram feitas em 13/12/2026 contra os arquivos públicos. Não são um contrato eterno da CVM: a implementação grava um fixture do cabeçalho e trata mudança de coluna como falha de parse, não como agenda vazia silenciosa.

## Como encaixa no app

Um codebase, `lib/`, Web e Android. O shell está em `lib/main.dart`. Abaixo de 900px a barra é `NavigationBar` com Resumo, Carteira, Proventos, Lançamentos e Config. De 900px para cima o sidebar tem 240px, fundo `#080E1C` → `#0A1428`, item ativo em esmeralda. `?tab=` de 0 a 4 escolhe essas cinco telas. O Resumo (`lib/pages/resumo.dart`) empilha cards com `AppCard` e, no desktop interno, quebra em duas colunas por volta de 860px.

`AppState` (`lib/state.dart`) segura um `Snapshot`, o câmbio, o tema e o status das cotações. A tela lê isso por `AppScope`. Posição ativa já tem regra: quantidade ausente ou positiva, e valor em reais de pelo menos um centavo (`isActive`). As classes são as de `classOrder` em `lib/models.dart`.

O encaixe:

- Modelos novos em `lib/models.dart`, no mesmo estilo de `Dividend` e `Txn` (`fromJson` tolerante com `toD`, campo opcional ausente não lança).
- Estado do feed ao lado do snapshot, não dentro dele. Arquivo novo, por exemplo `lib/feed.dart`, com carga, filtro, projeção dos proventos e o pedido de atualização.
- Tela nova `lib/pages/eventos.dart`, visual dos cards, chips e números tabulares que Proventos e Carteira já usam. Tema claro e escuro. Copia em pt-BR.
- Card "Próximos eventos" no Resumo, logo depois da grade de KPIs, largura inteira, no celular e no desktop.
- Persistência irmã da que `lib/storage.dart` já escolhe: no navegador, outra chave de `shared_preferences`; no Android, outro JSON em `path_provider`, escrito em arquivo temporário e renomeado. Chave sugerida: `comprei_no_topo_feed_v1` e arquivo `comprei_no_topo_feed.json`. Cache corrompido é descartado. Ele não pode derrubar a abertura da carteira, que hoje depende de `comprei_no_topo_state_v1` / `comprei_no_topo_state.json`.
- HTTP continua o pacote `http`, que as cotações já usam. ZIP e XML são dependências novas (`archive` e `xml`, ou equivalente enxuto) e `url_launcher` para abrir o documento. Entram no PR de implementação, não neste.

```text
Snapshot.dividends ──projeção local──► CorporateEvent (data com, pagamento)
assets/events_demo.json ─────────────► agenda, se a carteira é demo e o cache está vazio
IPE zip (Android ou proxy) ─────────► CorporateEvent de documento CVM
RSS (Android ou proxy) ─────────────► PortfolioNewsItem
                                              │
                                              ▼
                                    cache local do feed
                                              │
                         ┌────────────────────┼────────────────────┐
                         ▼                    ▼                    ▼
                    Resumo (3)           Agenda / Documentos     Notícias
```

## O que fica fora do snapshot

`Snapshot.toJson()` é o contrato da demo, do arquivo local e do import/export em Config. Evento de mercado e manchete envelhecem e não são lançamento do usuário. Colocá-los no snapshot quebraria o round-trip e misturaria dado público com a carteira.

O blob do feed guarda `fetchedAt`, a origem de cada lote e as listas já normalizadas. Exportar em Config continua chamando `exportJson()` em cima de `s.toJson()`. Importar um snapshot, ou restaurar a demo, apaga esse blob. Sem isso, um fato relevante de exemplo da PETR4 da demo sobreviveria numa carteira real que também tem PETR4.

## Modelos

### CorporateEvent

| Campo | Papel |
| --- | --- |
| `ticker` | Ticker da posição, como no snapshot (`PETR4`, `HGRU11`, `KLBN11`) |
| `assetClass` | Uma das chaves de `classOrder` |
| `eventType` | Conjunto fechado abaixo |
| `title` | Assunto curto. No provento local, inclui o rótulo (`Pagamento — JCP`) |
| `occursOn` | Data de calendário `AAAA-MM-DD` |
| `occursAt` | Hora opcional. Documento da CVM em geral não tem hora |
| `source` | `snapshot`, `demo`, `cvm-ipe`, `b3` |
| `documentUrl` | URL absoluta ou vazio |
| `isUpcoming` | Derivado, não é verdade vinda do JSON |
| `impactTag` | Derivado de `eventType`: `alto`, `medio`, `info` |

`eventType`:

| Tipo | O que é | Impacto |
| --- | --- | --- |
| `fato_relevante` | Fato Relevante | alto |
| `comunicado` | Comunicado ao Mercado | medio |
| `resultado` | Dados econômico-financeiros, press-release, demonstração | alto |
| `assembleia` | AGO, AGE, edital, ata | alto |
| `subscricao` | Subscrição, oferta, aumento por subscrição | alto |
| `desdobramento` | Desdobramento | alto |
| `grupamento` | Grupamento | alto |
| `data_com` | Último dia com direito, vindo do provento local | info |
| `pagamento` | Data de pagamento do provento local | info |
| `outro` | Categoria útil que não caiu acima | medio |

`isUpcoming` compara `occursOn` com o dia de hoje em `America/Sao_Paulo`. Meia-noite em UTC não pode empurrar o dia para trás: a data `2026-03-15` continua 15/03 num navegador em UTC. Hora, quando existe, também é interpretada nesse fuso.

Dois eventos são o mesmo quando coincidem ticker, `eventType`, `occursOn` e (`documentUrl` ou, se a URL vier vazia, `title`). A projeção local e um refresh não duplicam a linha.

KLBN4 e KLBN11 são o mesmo emissor. O documento entra uma vez por ticker que a carteira ainda tem. Filtrar KLBN4 não esconde o fato da Klabin.

### PortfolioNewsItem

| Campo | Papel |
| --- | --- |
| `ticker` | Ticker consultado, ainda ativo |
| `title` | Manchete, sem HTML |
| `summary` | Trecho curto, sem HTML. Pode ser vazio |
| `source` | Nome no fim da manchete do Google (`InfoMoney`) ou `Yahoo Finance` |
| `publishedAt` | Instante ISO-8601 em `America/Sao_Paulo` |
| `url` | Link que o RSS entregou. No Google, é o redirecionamento do Google Notícias |
| `category` | `resultado`, `provento`, `societario`, `mercado` |
| `sentiment` | `positivo`, `neutro`, `negativo` ou vazio |

Categoria por palavra no título, nesta ordem: resultado (resultado, balanço, earnings, trimestre, 1T–4T, ITR, DFP); provento (dividendo, JCP, provento, rendimento); societário (assembleia, fusão, aquisição, subscrição, desdobramento, grupamento, cisão); o resto é `mercado`. Sentimento de feed ao vivo fica vazio. O chip só aparece quando o campo veio preenchido num fixture. Não há modelo de sentimento.

## Fontes e estratégia sem assinatura

Nenhuma fonte abaixo pede chave para o caminho recomendado. A demo não chama nenhuma delas.

### O que já está no snapshot

`Dividend` tem `exDate`, `payDate`, `typeLabel`, `status`, `netAmount`. Isso cobre data com e pagamento de Ações BR, FIIs e o que mais a carteira já registrou, inclusive "A receber". É a fonte mais confiável, funciona offline e não depende de a B3 continuar com o JSON do site.

A projeção cria um `data_com` para `exDate` preenchido e um `pagamento` para `payDate` preenchido. O título leva o `typeLabel`. Valor líquido pode ir no título; o modelo não ganha campo de dinheiro. Proventos segue dono do total, da média e do gráfico.

### CVM Dados Abertos, IPE e ENET

Arquivo do ano corrente:

`https://dados.cvm.gov.br/dados/CIA_ABERTA/DOC/IPE/DADOS/ipe_cia_aberta_AAAA.zip`

Em 13/12/2026 o ZIP de 2026 tinha 2.048.407 bytes. Dentro, `ipe_cia_aberta_2026.csv` com cerca de 18 MB e 44.221 linhas. Separador `;`, Latin-1. Sem `Access-Control-Allow-Origin` na resposta. O portal descreve atualização semanal do ano corrente e do anterior; esse arquivo estava com `Last-Modified` na manhã do dia 13.

Colunas vistas nesse CSV:

`CNPJ_Companhia`, `Nome_Companhia`, `Codigo_CVM`, `Data_Referencia`, `Categoria`, `Tipo`, `Especie`, `Assunto`, `Data_Entrega`, `Tipo_Apresentacao`, `Protocolo_Entrega`, `Versao`, `Link_Download`.

`Link_Download` aponta para `https://www.rad.cvm.gov.br/ENET/frmDownloadDocumento.aspx?...`. Esse é o documento. O app abre a URL. Não raspa o formulário ASP.NET de consulta externa do Empresas.NET (`frmConsultaExternaCVM.aspx`): é frágil e não é a via de dados abertos.

Categorias que entram na agenda, pelo vocabulário real do arquivo:

| Categoria no IPE | `eventType` |
| --- | --- |
| Fato Relevante | `fato_relevante` |
| Comunicado ao Mercado | `comunicado`, salvo se o assunto disser subscrição, desdobramento ou grupamento |
| Dados Econômico-Financeiros | `resultado` |
| Assembleia | `assembleia` |
| Aviso aos Acionistas | `subscricao` quando o tipo/assunto for subscrição ou aumento; senão `comunicado` ou `assembleia` se for data de assembleia |
| Calendário de Eventos Corporativos | `outro` |
| Relatório Proventos | `pagamento` se a data for de pagamento; senão `outro` |
| Documentos de Oferta de Distribuição Pública | `subscricao` |

O maior bloco do arquivo de 2026 é "Valores Mobiliários negociados e detidos (art. 11)" (8.816 linhas), mais reuniões da administração, estatutos e políticas. Ficam de fora. Sem esse corte, a agenda da Petrobras vira uma lista de posições de acionistas.

Data do evento:

- Assembleia em que categoria, tipo, espécie ou assunto contém "edital" ou "convocação": `occursOn` = `Data_Referencia` (o dia da reunião pode estar no futuro).
- Ata e o restante dos documentos: `occursOn` = `Data_Entrega` (o dia em que o mercado pôde ler).

Uma entrega já protocolada cai em "Recentes", não em "Próximos", mesmo que `Data_Referencia` seja o fim do trimestre.

O cadastro `cad_cia_aberta.csv` (cerca de 1,5 MB no mesmo dia) tem `CNPJ_CIA`, `DENOM_SOCIAL`, `CD_CVM` e `SIT`. Não tem ticker. O elo é `Codigo_CVM`. O mapa ticker → CNPJ não sai desse CSV sozinho.

Padrão do repositório para dado público empacotado: `tool/fetch_logos.py` e `tool/fetch_benchmarks.py` geram asset; o app não busca logo em runtime. O mesmo serve para um `assets/issuer_map.json` público (raiz do ticker, CNPJ, código CVM, nome de pregão). A ferramenta de geração casa o catálogo público da B3 com o cadastro da CVM. O app filtra o ZIP por esse mapa. Ticker de ação BR sem linha no mapa fica sem documento CVM e entra na frase de status; o resto da agenda segue. O mapa não é carteira e não leva quantidade nem preço.

No aparelho a sequência é: baixar o ZIP do ano corrente (2 MB), inflar, ler o CSV em isolate, ficar só com CNPJ de emissores que a carteira tem e com as categorias da tabela, gravar o JSON pequeno. O ano anterior só entra se o usuário pedir passados além do que o cache já tem. Não há um GET por ticker para a CVM.

### FIIs

Informe mensal (`inf_mensal_fii_AAAA.zip`, cerca de 1,4 MB) é tabela de indicadores, não fatorelevante. Fora deste change.

Documentos eventuais de fundos estão em `https://dados.cvm.gov.br/dados/FI/DOC/EVENTUAL/DADOS/eventual_fi_AAAA.csv`. Em 13/12/2026 o de 2026 tinha 39.207.410 bytes e mistura todo fundo, não só os dez FIIs da demo. Baixar isso no telefone a cada atualização é o caminho errado. Datas de rendimento do FII saem do snapshot. Notícia do ticker entra no feed. Documento CVM de FII espera um filtro por CNPJ fora do aparelho, se o Bruno quiser isso num change futuro.

### B3

O site de companhias listadas fala com `https://sistemaswebb3-listados.b3.com.br/listedCompaniesProxy/CompanyCall/<rota>/<base64 do JSON>`. Rotas observadas em clientes públicos: `GetInitialCompanies`, `GetDetail`, `GetListedCashDividends`. O provento em dinheiro traz `lastDatePriorEx` (último dia com), `corporateAction`, `valueCash`, `typeStock`. Não é API publicada. O nome de pregão precisa de normalização (barra e espaço mudam o resultado) e a página tem teto.

Para data com e pagamento, o snapshot ganha. A B3 só entra se um fixture gravado mostrar desdobramento, grupamento ou subscrição com fator e data que o IPE não estrutura. A rota exata desse evento societário não entra no código até o fixture existir. Falha da B3 não esvazia a agenda.

### brapi

Plano gratuito: cota, um ticker por chamada, sem dividendos. Sem token, só um punhado de tickers de teste responde cotação. Notícias e FII detalhado estão em plano pago. Não serve o requisito de zero chave. As cotações do app já usam Yahoo. brapi não entra neste change.

### Notícias

Google Notícias, conferido em 13/12/2026:

`https://news.google.com/rss/search?q=PETR4&hl=pt-BR&gl=BR&ceid=BR:pt-419`

GET 200, `application/xml`, título `"PETR4" - Google Notícias`. Sem `Access-Control-Allow-Origin`. `Cross-Origin-Resource-Policy: same-site`. O próprio feed diz que o XML é para um leitor pessoal e não comercial. O app é isso: leitor da carteira de uma pessoa. Não republica o feed.

Consulta: ticker entre aspas, e o nome curto do emissor quando o mapa tiver (`"PETR4" OR "Petrobras"`). Depois do parse, a manchete só fica se o título ou o resumo contiver o ticker ou o nome curto. Isso corta o ruído de uma busca frouxa. Itens de dois tickers viram duas linhas, uma por ticker, para o filtro funcionar. Dedup por ticker + URL.

Yahoo Finance, mesmo dia: `https://feeds.finance.yahoo.com/rss/2.0/headline?s=NVDA` respondeu RSS (~14 KB) e também não mandou CORS. `finance.yahoo.com/rss/headline` redireciona para esse host. Serve de segunda fonte no Android para Stocks EUA e, se o Google voltar vazio, para o ticker `.SA`. Não dispara em paralelo com o Google para o mesmo ticker quando o Google já trouxe itens. O host `query1.finance.yahoo.com`, que as cotações usam, continua bloqueado na Web; módulo `quoteSummary` / `calendarEvents` (data de resultado de ação americana) fica adiado, no mesmo balde de "endpoint não oficial e com CORS".

InfoMoney publica `https://www.infomoney.com.br/feed/` com `Access-Control-Allow-Origin` só para o próprio site. É um feed geral de mercado, não um feed por ticker. Não é fonte.

Status Invest: o site tem XHR sem contrato, e é um dos produtos que este app substitui. Não é fonte.

Tickers consultados: posições ativas em `acoes_br`, `fiis`, `bdrs`, `stocks_eua`. Renda Fixa, Previdência, Tesouro e Cripto não geram busca. Uma posição que deixou de ser ativa some da tela na hora, mesmo que o cache ainda tenha a manchete.

### Quem faz o quê

| Fonte | Demo offline | Android | Web sem proxy | Web com proxy opt-in |
| --- | --- | --- | --- | --- |
| Proventos do snapshot | sim | sim | sim | sim |
| Fixture de demo | sim, se `kind == demo` | sim, até a primeira atualização ok | sim | sim, até a atualização ok |
| ZIP IPE do ano | não baixa | baixa e filtra local | CORS; não baixa | Worker filtra e devolve JSON |
| Google Notícias / Yahoo RSS | não baixa | busca explícita | CORS | Worker devolve JSON |
| B3 listados | não | só com fixture, depois | não na primeira versão | não na primeira versão |

## CORS, proxy, cache, limite e offline

O precedente está em `refreshQuotes`: no Android o `http` manda um user-agent de navegador; na Web o Yahoo costuma falhar e a frase é "Navegador bloqueou o Yahoo Finance (CORS) — no app Android funciona". Preço do snapshot permanece. O feed repete essa postura.

- Atualizar é um botão na tela Eventos, como o refresh de cotações. Abrir o app não dispara dezenas de RSS.
- Web sem URL de proxy: o botão não fica mudo. Ele tenta, e se o navegador bloquear, a frase diz que a Web não alcança CVM nem RSS, que o Android alcança, e que a agenda local continua. Não tenta de novo sozinho a cada abertura.
- Android: um ZIP do IPE por atualização; RSS com no máximo três pedidos ao mesmo tempo; a primeira leva os oito maiores tickers elegíveis por valor em reais; um controle "Buscar os outros" pede o restante. TTL do lote CVM: 12 horas. TTL de notícia por ticker: 60 minutos. O botão ignora o TTL.
- Cache válido sobrevive a falha de rede. A frase diz a hora da última busca que deu certo.
- Demo sem cache: fixtures. Carteira importada sem cache e sem rede: proventos locais e um vazio honesto para documento e notícia.
- O parse do CSV de 18 MB roda fora da isolate de UI.

Proxy, se o Bruno pedir num change seguinte: um Cloudflare Worker que ele mesmo publica. Config guarda a URL; vazia significa desligado. O Worker só busca `dados.cvm.gov.br` e os dois hosts de RSS, devolve JSON já filtrado por uma lista de CNPJ ou por uma consulta, e cacheia o ZIP na borda. Não recebe o snapshot, não vê quantidade e não vê meta. A lista de CNPJ ou de tickers, essa ele vê. Por isso a URL não vem preenchida e a primeira versão nem mostra o campo como caminho padrão. Proxy aberto de terceiros (allorigins e afins) fica de fora: a carteira não passa por um intermediário que o Bruno não controla.

## UX e navegação

Uma destino só, **Eventos**, com três segmentos: **Agenda**, **Documentos**, **Notícias**. Três itens no menu lotariam o sidebar e estourariam a barra do celular.

Agenda, padrão ao abrir:

- Grupo "Próximos": `isUpcoming`, data crescente.
- Grupo "Recentes": não próximos, `occursOn` nos últimos 14 dias, data decrescente.
- Filtros em chips, no padrão de Proventos: ticker ou nome, classe (`classMeta`), tipo de evento, e o recorte Próximos / Recentes / Todos.
- Linha: data `dd/MM`, logo que já existe, ticker, chip do tipo, título, tag de impacto. Toque com `documentUrl` abre o documento fora do app. Sem URL, a linha não finge um link.

Documentos: só linhas com origem `cvm-ipe` ou `demo` de documento, mais novas primeiro, mesmos filtros de ticker, classe e tipo.

Notícias: lista contínua, mais novas primeiro, filtro de ticker e de categoria. Toque abre a URL. Sentimento só se o campo vier preenchido.

Desktop (≥ 900px): o sidebar ganha **Eventos** entre Proventos e Lançamentos, ícone de calendário, mesmo tratamento de item ativo. Os cinco rótulos de hoje permanecem. A largura continua 240px. O conteúdo troca no `IndexedStack` estendido; não é uma sexta página no sentido de `?tab=`.

Celular (< 900px): a `NavigationBar` permanece com exatamente cinco destinos, os rótulos atuais, `selectedIndex` sempre nesse intervalo. Eventos abre como rota empurrada, com voltar, por cima do shell. O voltar retorna à aba de onde o usuário veio. Entradas: o card do Resumo e o controle "Ver agenda" desse card. Não há gesto escondido.

`?tab=` de 0 a 4 não muda de significado. `?view=eventos` abre Eventos na primeira carga. Se os dois vierem, Eventos abre e o tab por baixo fica o que `?tab=` pediu, para o voltar no celular cair nele.

Resumo: o card senta depois da grade de KPIs, antes de rentabilidade e do top 5, padding 28 no desktop e 16 no celular, como o resto da página. Até três próximos eventos da carteira ativa. Cada linha tem data, ticker e título. "Ver agenda" abre Eventos. Carteira demo deixa explícito que o card é demonstração. Zero próximos: a frase "Nenhum evento futuro na carteira" e o atalho continua.

Classes sem documento (Renda Fixa, Previdência, Tesouro, Cripto), quando filtradas, explicam que não há protocolo CVM para aquela classe. Isso é vazio, não erro.

## Estados vazio e erro

| Situação | O que a tela faz |
| --- | --- |
| Demo, sem rede, sem cache | Fixture rotulado |
| Carteira real, sem cache, sem rede | Datas dos proventos locais; documentos e notícias em vazio com o motivo |
| Atualização ok | Substitui o lote daquela origem; proventos locais continuam |
| Falha no meio | Mantém o cache anterior e diz quantos tickers ficaram de fora |
| CORS na Web | Frase no mesmo tom das cotações; dados anteriores ficam |
| Cache ilegível | Apaga o cache do feed; a carteira abre |
| Ticker sem CNPJ no mapa | Status curto; os outros tickers seguem |
| Busca de notícia sem manchete que cite o ticker | Lista vazia daquele ticker, sem completar com notícia genérica de mercado |

## Decisões para o Bruno

Recomendação já escrita na spec, para o sim destravar a implementação. Outra escolha volta para `proposal.md` e para a spec, não para um atalho no código.

1. **Barra do celular.** Recomendado: cinco itens, Eventos por rota a partir do Resumo, item extra só no sidebar. Um sexto rótulo ("Eventos" ao lado de "Lançamentos" e "Proventos") comprime o `NavigationBar`.
2. **Worker.** Recomendado: fora da primeira implementação. A Web fica honesta sobre CORS. Se a agenda ao vivo no navegador for obrigatória no dia a dia, o change seguinte adiciona a URL opt-in do Worker self-hosted, com allowlist e sem snapshot no pedido.
3. **Notificação.** Recomendado: nenhuma. Push pede permissão, canal no Android e, para digest de verdade, algo rodando com o app fechado. O card do Resumo cobre "o que vem aí" enquanto o app está aberto.
4. **Oito tickers por atualização.** Recomendado por educação com o RSS, que não publica cota e pede não-comercial. "Buscar os outros" existe para o resto da carteira.
5. **Documento de FII.** Recomendado: não baixar os ~39 MB. Rendimento local e notícia cobrem o FII nesta versão.
6. **Cripto no feed.** Recomendado: de fora. BTC devolve ruído que não é evento da carteira. Se quiser manchete de BTC, a spec passa a incluir `cripto` na lista elegível.
