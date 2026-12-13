# Proxy opt-in para IPE e notícias na Web

Discovery only. Este PR não altera `lib/`, `web/`, `android/`, `pubspec.yaml` nem o workflow. O workflow do Worker entra no PR de código, como a spec descreve. A implementação começa depois de um sim do maintainer, como manda `openspec/AGENTS.md`.

O change `add-events-calendar-and-news` deixou o Worker de fora e a Web honesta sobre CORS. Bruno confirmou que a Web precisa dos dados ao vivo. Este change escreve esse caminho. Os changes irmãos `fii-documents`, `android-event-notifications` e `empty-state-humor` saem no mesmo PR e não se implementam aqui.

## Problema

No Android, atualizar Eventos baixa o ZIP do IPE e o RSS. Na Web, `dados.cvm.gov.br` e `news.google.com` não mandam `Access-Control-Allow-Origin`. O botão explica o bloqueio e fica na demo ou no cache. Quem usa o site no dia a dia não vê fato relevante nem manchete dos tickers da carteira.

## Resultado para o usuário

Um workflow de GitHub Actions publica o Worker na conta Cloudflare do Bruno. Em Config ele cola o endereço https, que passa a viajar no backup da carteira, e um token, que fica só no aparelho. A Web passa a atualizar o IPE, as notícias e as cotações por esse endereço, um símbolo ou um ticker por pedido. Sem o endereço, o app se comporta como hoje: demo, cache e a frase literal de CORS. O pedido não leva o snapshot.

## Objetivos

- Código em `worker/` e deploy por GitHub Actions, com os segredos `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID` e `WORKER_AUTH_TOKEN`.
- URL opcional `workerUrl` no snapshot exportado. Token só nas configurações locais, fora do snapshot, do export e do Git.
- Worker com allowlist, cache na borda, limite de taxa por tipo de pedido e recusa de qualquer corpo que pareça snapshot.
- Na Web, com URL e token, o botão de Eventos obtém o ZIP do IPE e o RSS, e o botão de cotações obtém um símbolo por pedido. Com URL vazia, ou se o Worker falhar, demo, cache e preços do snapshot permanecem.
- Confirmar na spec que Cripto continua fora do feed de notícias. A cotação de cripto que o app já faz (`BTC-BRL`) continua, também pelo Worker.
- Plano gratuito: o Worker não interpreta o CSV do IPE. Ele entrega o ZIP; o app filtra. A cotação é JSON pequeno e também segue sem parse obrigatório no Worker.

## Fora de escopo

- Mandar a carteira inteira num único pedido de cotação. É um símbolo por request.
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

- `events-calendar-and-news` — Worker opt-in para IPE e RSS, e o cenário que trava Cripto fora do feed. Delta em `specs/events-calendar-and-news/spec.md`.
- `benchmarks-and-charts` — a Web com URL e token pede cada cotação ao Worker. Sem URL, a frase de CORS permanece. Delta em `specs/benchmarks-and-charts/spec.md`.
- `transactions-and-import` — `workerUrl` entra no snapshot; o token não entra. Delta em `specs/transactions-and-import/spec.md`.

## Critérios de sucesso

- URL vazia: a Web mostra a frase literal de CORS do feed, a demo ou o cache ficam, e nenhum pedido sai para um proxy.
- URL e token válidos: a atualização da Web recebe o ZIP do ano corrente, manchetes dos tickers elegíveis (no máximo oito na primeira leva, três em paralelo) e a cotação, um símbolo por pedido.
- O pedido do IPE não contém lista de CNPJ nem o snapshot. Notícia e cotação levam um identificador por vez.
- Posição em Cripto não gera pedido de notícia. Pode gerar pedido de cotação, como o app já faz hoje.
- Falha, 401, 429 ou JSON inválido preservam o cache e o preço do snapshot, com status literal.
- Exportar o snapshot inclui `workerUrl` quando estiver preenchida e não inclui o token, eventos nem notícias.
