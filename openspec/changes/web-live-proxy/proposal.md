# Proxy opt-in para IPE e notícias na Web

Discovery only. Este change não altera `lib/`, `web/`, `android/`, `pubspec.yaml` nem workflows. A implementação começa depois de um sim do maintainer, como manda `openspec/AGENTS.md`.

O change `add-events-calendar-and-news` deixou o Worker de fora e a Web honesta sobre CORS. Bruno confirmou que a Web precisa dos dados ao vivo. Este change escreve esse caminho. Os changes irmãos `fii-documents`, `android-event-notifications` e `empty-state-humor` saem no mesmo PR e não se implementam aqui.

## Problema

No Android, atualizar Eventos baixa o ZIP do IPE e o RSS. Na Web, `dados.cvm.gov.br` e `news.google.com` não mandam `Access-Control-Allow-Origin`. O botão explica o bloqueio e fica na demo ou no cache. Quem usa o site no dia a dia não vê fato relevante nem manchete dos tickers da carteira.

## Resultado para o usuário

Bruno publica, na conta Cloudflare dele, um Worker gratuito. Em Config ele cola o endereço https e um token. A Web passa a atualizar o IPE e as notícias por esse endereço. Sem o endereço, o app se comporta como hoje: demo, cache e a frase literal de CORS. O pedido não leva o snapshot. Cotações continuam no fluxo do Yahoo, com a frase de bloqueio que já existe.

## Objetivos

- Campo de URL e de token em Config, vazios por padrão, gravados nas configurações locais e fora de `Snapshot.toJson()`.
- Worker com allowlist, cache na borda do arquivo público, limite de taxa e recusa de qualquer corpo que pareça snapshot.
- Na Web, com URL preenchida, o botão de atualizar obtém o ZIP do IPE e o RSS. Com URL vazia, ou se o Worker falhar, demo e cache permanecem.
- Confirmar na spec que Cripto continua fora do feed, com ou sem Worker.
- Plano gratuito: o Worker não faz o parse do CSV do IPE (o limite de CPU é 10 ms). Ele entrega o ZIP com CORS; o app filtra no aparelho, como o Android já filtra.

## Fora de escopo

- Cotações do Yahoo (`query1.finance.yahoo.com`). A frase de CORS das cotações permanece.
- Documentos de FII e o CSV de ~39 MB. Isso é o change `fii-documents`. O contrato do Worker deixa um gancho de extrato estático para esse change.
- Notificação, FCM e busca com o app fechado. Isso é o change `android-event-notifications`.
- Proxy de terceiros (allorigins e afins).
- Abrir PDF pelo Worker. O toque continua abrindo `documentUrl` no navegador do sistema.
- Conta de usuário, sync, analytics e log que grave ticker ou CNPJ.
- Colocar Cripto em `newsClasses`.

## Limites de escopo

- Um codebase, `lib/`, Web e Android. O Android continua podendo falar direto com a CVM e com o RSS quando a URL está vazia. Com URL preenchida, o Android também pode usar o Worker; o caminho direto permanece como reserva se o Worker falhar.
- O único JSON de carteira no Git continua sendo `assets/initial_snapshot.json`.
- O Worker é do Bruno. A URL não vem preenchida no binário. Sem URL, o app não envia ticker nem CNPJ a intermediário nenhum.

## Capacidades

- `events-calendar-and-news` — a atualização explícita ganha o Worker opt-in, e o feed de notícias ganha o cenário que trava Cripto fora. Delta em `specs/events-calendar-and-news/spec.md`.

`benchmarks-and-charts` não muda. A frase "Navegador bloqueou o Yahoo Finance (CORS) — no app Android funciona" continua sendo o status de cotação bloqueada.

## Critérios de sucesso

- URL vazia: a Web mostra a frase literal de CORS do feed, a demo ou o cache ficam, e nenhum pedido sai para um proxy.
- URL e token válidos: a atualização da Web recebe o ZIP do ano corrente e manchetes dos tickers elegíveis, no máximo oito na primeira leva, três em paralelo.
- O pedido do IPE não contém lista de CNPJ nem o snapshot. O pedido de notícia leva um ticker por vez, nunca a carteira.
- Posição em Cripto, mesmo sendo a maior da carteira, não gera consulta.
- Falha, 401, 429 ou JSON inválido preservam o cache e o status é literal.
- Exportar o snapshot não inclui URL, token, eventos nem notícias.
