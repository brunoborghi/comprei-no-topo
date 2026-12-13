# Documentos de FII a partir dos dados abertos da CVM

Discovery only. Este change não altera `lib/`, `web/`, `android/`, `pubspec.yaml` nem workflows. A implementação começa depois de um sim do maintainer, como manda `openspec/AGENTS.md`.

O calendário deixou documento de FII de fora por causa do CSV de fundos, cerca de 39 MB. Bruno confirmou que relatório gerencial, fato relevante e informe entram. Este change descreve como fazer isso sem baixar o arquivo inteiro em toda atualização e sem mandar o snapshot a lugar nenhum.

## Problema

FIIs da carteira já mostram data com e pagamento, porque isso sai do snapshot, e já podem aparecer no feed de notícias. Não mostram o relatório gerencial, o fato relevante nem o informe mensal que a CVM publica. O arquivo que mistura esses documentos com o resto dos fundos tinha 39.207.410 bytes em 13/12/2026. Baixar isso no telefone a cada toque, ou parsear isso num Worker gratuito, é o caminho que o discovery anterior recusou.

## Resultado para o usuário

Na agenda e em Documentos, o FII ativo passa a ter fato relevante, relatório gerencial, assembleia (edital e ata) e um card de informe com patrimônio, resultado e vacância. Na Web isso chega pelo extrato público pequeno, via Worker quando a URL existe, e o aparelho filtra os próprios CNPJs. No Android, sem Worker, o CSV grande só desce em Wi-Fi, com pedido condicional, no máximo quando o arquivo da CVM mudou. Sem rede e sem cache, ficam as datas do snapshot e o vazio honesto.

## Objetivos

- Incluir, para FII ativo com CNPJ resolvido, `fato_relevante`, `relatorio_gerencial`, `assembleia` (`AGO` e `EDITAL AGO`) e `informe_mensal`.
- O informe mensal vira um card com patrimônio do ZIP mensal (`Patrimonio_Liquido`) e resultado e vacância do ZIP trimestral. Enquanto o trimestral não foi lido, resultado e vacância mostram "—". Sem imóvel, a vacância mostra "não se aplica". Esses números não entram na notificação.
- Gerar um extrato público (todos os FIIs, só os tipos pedidos) fora do aparelho e fora do plano gratuito do Worker. O app filtra por CNPJ localmente.
- No Android sem esse extrato, baixar o CSV com `If-None-Match`, só em rede não medida, parse em isolate, cache do resultado pequeno.
- O app baixa `registro_fundo_classe.zip` para atualizar CNPJ e situação. O ticker sai de `assets/issuer_map.json`. Nome ambíguo não escolhe CNPJ. O `cad_fi.csv` não é a fonte. No Android o ZIP grande do cadastro só vem em Wi-Fi, com cache de 7 dias. Na Web, o Worker repassa o ZIP; sem Worker, vale o mapa embarcado.
- Tirar FII da frase "esta classe não tem protocolo CVM". Renda Fixa, Previdência, Tesouro e Cripto continuam nela.

## Fora de escopo

- Regulamento, aviso ao mercado, `AGE` e demonstração financeira anual. Entram `AGO` e `EDITAL AGO`, mapeados para `assembleia`.
- Tratar o informe como fato relevante. O card mostra os três números na tela de Documentos; a notificação continua sem valor.
- Baixar o PDF. O link, quando existe, abre no navegador. Relatório e fato relevante apontam para `fnet.bmfbovespa.com.br`; o Worker não busca esse host.
- Informe anual como documento próprio. O trimestral entra só para preencher resultado e vacância do card, porque o mensal não tem essas colunas.
- Cripto no feed de notícias. Continua de fora, como o change `web-live-proxy` confirma.
- Proxy de terceiros e plano pago da Cloudflare como caminho padrão.

## Limites de escopo

- Um codebase, Web e Android. Os dois usam o mesmo modelo de evento.
- O extrato e o mapa são dado público. O único JSON de carteira no Git continua sendo `assets/initial_snapshot.json`. Fixture de documento de FII, se entrar no PR de código, usa ticker que a demo já tem e título fictício.
- O CNPJ da carteira não vai no pedido. Quem filtra a lista do usuário é o aparelho.

## Capacidades

- `events-calendar-and-news` — o conjunto de `eventType` cresce, a proibição de baixar o CSV de fundos sai, e entra o requisito de documento de FII. Delta em `specs/events-calendar-and-news/spec.md`.

## Critérios de sucesso

- Um fato relevante de FII ativo vira `fato_relevante` de impacto alto, origem `cvm-fii`, com o link do CSV, na data de recebimento.
- Um relatório gerencial do mesmo fundo vira `relatorio_gerencial`, impacto médio, e não vira fato relevante.
- Informe mensal vira um card `informe_mensal`, impacto `info`, sem URL, uma competência por CNPJ (a versão maior), com patrimônio e, quando o trimestral estiver lido, resultado e vacância.
- `EDITAL AGO` vira `assembleia` na data de competência. `AGO` vira `assembleia` na data de recebimento. Regulamento não vira evento.
- Regulamento no mesmo CSV não vira evento.
- A Web sem URL de Worker não baixa os 39 MB. A Web com URL baixa o extrato, não o CSV, e não manda a lista de CNPJs.
- O Android em rede móvel não baixa os 39 MB no gesto padrão. Em Wi-Fi, um 304 não reprocessa o arquivo.
- FII deixa de cair na frase de classe sem protocolo. Cripto continua caindo, e continua fora do RSS.
- `Snapshot.toJson()` segue sem eventos.
