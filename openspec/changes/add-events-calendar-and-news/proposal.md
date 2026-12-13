# Calendário de eventos, documentos CVM e feed de notícias

Discovery only. Este change não altera `lib/`, `web/`, `android/`, `pubspec.yaml` nem workflows. A implementação começa depois de um sim do maintainer, como manda `openspec/AGENTS.md`.

## Problema

O Comprei no Topo já cobre patrimônio, classes, proventos realizados, lançamentos e benchmarks. Falta o que Bruno consulta todo dia no Investidor 10 Pro e no Status Invest Bull:

- um **Calendário de Eventos Corporativos e Documentos CVM** da carteira: Fatos Relevantes, Comunicados ao Mercado, data com e pagamento de proventos, divulgação de resultados, assembleias, subscrições e desdobramentos;
- um **Feed de Notícias** restrito aos tickers que ele ainda tem na carteira.

Sem isso, a carteira local mostra quanto o ativo vale e quanto já pagou, e não mostra o que a companhia acabou de protocolar na CVM nem o que acontece na semana que vem.

## Resultado para o usuário

Bruno abre uma agenda da própria carteira, no mesmo app Flutter da Web e do Android. A carteira demo abre com eventos e notícias de exemplo, sem chave e sem rede. No Android, um toque em atualizar busca documentos públicos da CVM e manchetes públicas dos tickers ativos. Na Web, se o navegador bloquear a origem, a tela explica o bloqueio e continua com o que já estava salvo. Nada da carteira vai para um servidor do app.

## Objetivos

- Mostrar, por ticker ativo, os tipos de evento acima, com data em `America/Sao_Paulo`, origem, link do documento quando existir, e um recorte de impacto.
- Projetar data com e pagamento a partir dos proventos que o snapshot já guarda, sem rede.
- Trazer Fatos Relevantes, comunicados, resultados e assembleias do IPE de companhias abertas (Dados Abertos CVM), filtrados no aparelho.
- Mostrar notícias só de posições ativas em Ações BR, FIIs, BDRs e Stocks EUA.
- Encaixar a tela no sidebar de 240px e, no celular, sem um sexto item na barra inferior.
- Colocar no Resumo um card compacto com os próximos eventos.
- Manter o schema do snapshot estável: eventos e notícias não entram no JSON de importar/exportar.

## Fora de escopo

- Conta, sync, analytics, push, e-mail e digest.
- Ordem de compra ou venda, e qualquer edição do calendário da companhia.
- Substituir a aba Proventos. O calendário lê datas; os totais e o gráfico continuam lá.
- Chave de API obrigatória. brapi fica de fora deste caminho: o plano gratuito não inclui dividendos, e notícias pedem plano pago.
- Endpoints não publicados do Status Invest, do Investidor 10 ou de qualquer terminal pago.
- Baixar no aparelho o CSV de documentos eventuais de todos os fundos (`eventual_fi_AAAA.csv`, cerca de 39 MB em 13/12/2026).
- Tratar informe mensal de FII como se fosse um fato relevante. É outro conjunto, de indicadores.
- Classificador de sentimento. O campo existe no modelo e fica vazio no feed ao vivo.
- Notícias de Renda Fixa, Previdência, Tesouro Direto e Cripto.
- Proxy público compartilhado ligado por padrão. Um Worker opcional, desligado, é decisão do Bruno antes do código.
- Mudar o significado de `?tab=` de 0 a 4.

## Limites de escopo

- Um codebase, `lib/`, Web e Android. Sem segundo app e sem backend obrigatório.
- A carteira demo (`source.kind == demo`) e a carteira importada usam o mesmo código. A demo não é descrita como export de terminal pago.
- O único JSON de carteira no Git continua sendo `assets/initial_snapshot.json`. Fixtures de evento e notícia, se entrarem na implementação, são exemplos rotulados, com os tickers fictícios que a demo já usa. Sem posição, quantidade ou valor real.
- Cotações ao vivo continuam no fluxo que já existe (Yahoo, explícito, com a mensagem de CORS na Web). Este change não mexe nesse fluxo.
- Documento CVM abre no navegador do sistema. O app não extrai texto de PDF.
- Privacidade: o ZIP anual do IPE é o arquivo inteiro do ano. A CVM não recebe a lista de tickers. A filtragem é local. Já o RSS de notícias pede um ticker por vez, então Google ou Yahoo veem essa consulta. Atualizar notícias é um gesto explícito, no mesmo espírito do botão de cotações.

## Capacidades

- `events-calendar-and-news` — capacidade nova. Spec delta em `specs/events-calendar-and-news/spec.md`.
- `portfolio-overview` — o Resumo ganha o card "Próximos eventos" e um atalho para a agenda, sem alterar a barra de cinco itens. Spec delta em `specs/portfolio-overview/spec.md`.

Proventos, lançamentos, benchmarks e o contrato de import/export permanecem como estão. O cache de eventos e notícias fica num blob irmão, fora de `Snapshot.toJson()`.

## Critérios de sucesso

- Com a demo e sem rede, a agenda e o feed abrem com dados de exemplo rotulados, e o Resumo mostra até três próximos eventos.
- Data com e pagamento de um provento do snapshot aparecem na agenda mesmo se toda fonte externa falhar.
- Um fato relevante do IPE de uma ação BR ativa vira um `CorporateEvent` com link `rad.cvm.gov.br`, data de calendário em São Paulo e impacto alto.
- Notícia cujo ticker não está entre as posições ativas não aparece.
- Viewport abaixo de 900px continua com cinco destinos: Resumo, Carteira, Proventos, Lançamentos, Config. `?tab=` de 0 a 4 abre as mesmas telas de hoje.
- Viewport de 900px ou mais mostra Eventos no sidebar de 240px.
- Na Web, falha de CORS mantém demo ou cache e explica o bloqueio. No Android, a mesma atualização consegue buscar o ZIP do IPE.
- Importar um snapshot ou restaurar a demo apaga o cache do feed, para a demo não vazar para a carteira real e vice-versa.
- `Snapshot.toJson()` / `fromJson()` segue com posições, lançamentos, proventos, meses e metas. O teste da demo continua passando sem campo novo no snapshot.

## Decisões que o Bruno confirma antes do código

O desenho e as specs já fecham um caminho recomendado, para um sim ser implementável. Se a resposta for outra, a spec muda antes de `lib/`.

1. **Celular.** Eventos entra no sidebar do desktop e, no celular, abre por rota por cima do shell (atalho no card do Resumo). A barra inferior permanece com cinco itens. Alternativa rejeitada no desenho: sexto item, ou esconder Lançamentos atrás de "Mais".
2. **Proxy.** Primeira versão sem Worker. Android fala direto com a CVM e com o RSS. Web usa demo e cache, e explica o CORS. Um Cloudflare Worker self-hosted, URL vazia em Config, fica para um change seguinte se a Web precisar do feed ao vivo.
3. **Aviso.** Sem notificação e sem digest. O card do Resumo é o aviso dentro do app.
4. **Notícias na primeira atualização.** Os oito maiores tickers elegíveis por valor em reais, com ação explícita para buscar o resto. Concorrência de três pedidos.
5. **FII.** Datas de rendimento saem do snapshot. Documento CVM de FII não entra na primeira busca, por causa do tamanho do arquivo de eventuais de fundos.
