# Tarefas

Ordem de implementação, depois que o Bruno aprovar esta proposta. Cada bloco termina em algo verificável. Não misturar com este PR de discovery: aqui não se edita `lib/`, `web/`, `android/`, `pubspec.yaml` nem workflow.

## 1. Modelos e fixtures da demo

- [x] Acrescentar `CorporateEvent` e `PortfolioNewsItem` em `lib/models.dart`, com `fromJson` tolerante e o conjunto fechado de `eventType` e de categoria.
- [x] Calcular `isUpcoming` e `impactTag` no código, em `America/Sao_Paulo`, ignorando impacto que venha no JSON.
- [x] Criar `assets/events_demo.json` e `assets/news_demo.json` só com tickers que já estão na demo, títulos claramente fictícios, `source` de demonstração, e sentimento vazio.
- [x] Declarar os assets no `pubspec.yaml` no PR de implementação.
- [x] Teste: parse dos fixtures; data `2026-03-15` não vira 14/03; impacto de `fato_relevante` é `alto` e de `pagamento` é `info`.

## 2. Projeção dos proventos e cache fora do snapshot

- [x] Projetar `data_com` e `pagamento` a partir de `Snapshot.dividends`, com dedup por ticker, tipo, data e título.
- [x] Gravar o feed em chave irmã (`comprei_no_topo_feed_v1` na Web, `comprei_no_topo_feed.json` no Android), no mesmo estilo temporário-e-rename do storage atual.
- [x] Cache ilegível é apagado; `load()` da carteira não muda de contrato.
- [x] Importar snapshot e restaurar a demo apagam o cache do feed.
- [x] Teste: `Snapshot.toJson()` não ganha chave de evento nem de notícia; o teste `demo_snapshot_test` segue verde; um provento "A receber" gera duas linhas.

## 3. Mapa de emissor e provider do IPE

- [x] Ferramenta em `tool/` que gera `assets/issuer_map.json` público (raiz do ticker, CNPJ, código CVM, nome curto) a partir do cadastro da CVM e do catálogo público da B3. Sem quantidade e sem preço.
- [x] Cobrir pelo menos as ações BR da demo. Ticker ausente vira status, não falha geral.
- [x] Provider que baixa `ipe_cia_aberta_<ano>.zip`, lê o CSV em Latin-1 e `;` fora da isolate de UI, aplica a tabela de categorias do `design.md`, e mapeia edital de assembleia para `Data_Referencia` e o resto para `Data_Entrega`.
- [x] Guardar um fixture pequeno do cabeçalho e de uma linha sintética no teste, para mudança de coluna falhar o teste em vez de zerar a agenda.
- [x] Teste: linha de Fato Relevante entra; linha de art. 11 não entra; FII não dispara download de `eventual_fi`.

## 4. Provider de notícias

- [x] Cliente do RSS do Google Notícias (`hl=pt-BR&gl=BR&ceid=BR:pt-419`) e, como reserva para ação americana ou lote vazio, do RSS de headline do Yahoo.
- [x] Filtro estrito: ticker ou nome curto no título ou no resumo; só classes `acoes_br`, `fiis`, `bdrs`, `stocks_eua`; só posição ativa na hora de exibir.
- [x] Categoria por palavra, sentimento vazio no RSS, dedup por ticker e URL.
- [x] Primeira busca: oito maiores por valor em reais, concorrência 3, controle para o restante.
- [x] Teste: manchete sem o ticker é descartada; ticker inativo some; nono ticker não é pedido na primeira busca.

## 5. Atualização, TTL e CORS

- [x] Botão de atualizar na tela Eventos. Abrir o app não busca sozinho.
- [x] TTL de 12 horas para o lote CVM e de 60 minutos por ticker de notícia; o botão ignora o TTL.
- [x] Android: user-agent no mesmo espírito de `refreshQuotes`. Web: mensagem de CORS no tom da frase que já existe para o Yahoo, dados anteriores preservados.
- [x] URL de proxy ausente. Nenhum pedido a intermediário.
- [x] Falha parcial não apaga cache bom. Eventos `snapshot` sobrevivem a um lote `cvm-ipe` novo.
- [x] Teste de unidade do status: lote falho mantém a lista anterior; Web bloqueada produz a frase de CORS.

## 6. Tela Eventos

- [x] `lib/pages/eventos.dart` com segmentos Agenda, Documentos e Notícias, `AppCard`, chips e tema claro/escuro.
- [x] Agenda: grupos Próximos e Recentes (14 dias), filtros de ticker, classe, tipo e recorte.
- [x] Documentos: só origem CVM ou documento de demo, mais novo primeiro.
- [x] Notícias: lista, filtro de ticker e categoria, chip de sentimento só se o campo vier preenchido.
- [x] Toque com URL abre fora do app (`url_launcher`); data com local não abre navegador.
- [x] Vazios: classe sem protocolo, carteira real sem cache, busca sem manchete.
- [x] Teste de widget dos três segmentos, do filtro vazio e do vazio de Renda Fixa.

## 7. Resumo e navegação

- [x] Card "Próximos eventos" depois da grade de KPIs, no máximo três linhas, "Ver agenda", rótulo de demo quando for o caso, frase de nenhum evento futuro.
- [x] Desktop: item Eventos no sidebar de 240px, entre Proventos e Lançamentos, sem tirar os cinco rótulos atuais.
- [x] Celular: `NavigationBar` com exatamente cinco destinos; Eventos é rota com voltar a partir do card; `selectedIndex` permanece de 0 a 4.
- [x] `?tab=` de 0 a 4 inalterado. `?view=eventos` abre Eventos na primeira carga.
- [x] Teste de widget: viewport a 400px não tem sexto destino; viewport a 1100px mostra o item Eventos; `?tab=2` continua em Proventos.

## 8. Verificação

- [x] `flutter analyze` e `flutter test` limpos.
- [x] Os dois builds do workflow continuam possíveis (`flutter build web` e `flutter build apk`), sem mudança de CI neste escopo além do que o PR de código precisar para o teste novo.
- [x] Conferir no navegador e num viewport estreito: demo abre a agenda sem rede, o card do Resumo navega, voltar no celular cai no Resumo, filtro de ticker e estado vazio se comportam como a spec.
- [x] Confirmar que exportar JSON em Config não inclui o feed.
