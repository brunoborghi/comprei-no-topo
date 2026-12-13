# Tarefas

Ordem de implementação, depois que o Bruno aprovar esta proposta. Não misturar com o PR de discovery: aqui não se edita `lib/`, `web/`, `android/`, `pubspec.yaml` nem workflow.

O `GET /v1/fii-extract` pressupõe o Worker do change `web-live-proxy`. O fallback Android em Wi-Fi pode ser implementado sem esse Worker.

## 1. Modelo

- [ ] Acrescentar `relatorio_gerencial` e `informe_mensal` ao conjunto fechado. JSON desconhecido continua caindo em `outro`.
- [ ] Impacto: `relatorio_gerencial` é `medio`, `informe_mensal` é `info`. Valor gravado no JSON não vence a regra.
- [ ] Documentos listam origens `cvm-ipe`, `cvm-fii`, `cvm-fii-informe` e documento de demonstração.
- [ ] FII sai do conjunto sem protocolo CVM. Renda Fixa, Previdência, Tesouro e Cripto permanecem.
- [ ] Teste: fato relevante de FII tem impacto alto; informe tem impacto `info` e URL vazia; regulamento não vira evento.

## 2. Mapa e extrato

- [ ] Estender `tool/fetch_issuer_map.py` (ou tool irmão) para FII listado: ticker, CNPJ em 14 dígitos, nome curto. Sem quantidade e sem preço.
- [ ] `tool/fetch_fii_extract.py` lê `eventual_fi_AAAA.csv` (fato, relatório, `AGO`, `EDITAL AGO`), o ZIP mensal e o ZIP trimestral, e grava o extrato público.
- [ ] Estender o mapa de emissores com FII. O app baixa `registro_fundo_classe.zip` (não adivinha CNPJ por nome): Wi-Fi, condicional, no máximo a cada 7 dias fora do botão, e `GET /v1/registro-fundo` na Web. Sem Worker, a Web usa o mapa embarcado.
- [ ] Fixture de teste com cabeçalho real e linhas sintéticas. Mudança de coluna falha o teste em vez de zerar a agenda.
- [ ] Fixture de demo, se houver, só com ticker de FII que a demo já tem e título fictício. Nenhuma linha real de carteira.

## 3. Atualização

- [ ] Web sem URL de Worker: não baixa o CSV de 39 MB nem o ZIP do informe. Cache ou demo permanecem, status literal.
- [ ] Web ou Android com URL: `GET /v1/fii-extract` sem `cnpj` e sem `ticker`. O app filtra pelos FIIs ativos.
- [ ] Android sem URL, em Wi-Fi: GET condicional do CSV e do informe. 304 não reprocessa. Rede móvel não baixa o CSV no gesto padrão e oferece o controle explícito.
- [ ] Parse fora da isolate de UI. Ano corrente por padrão.
- [ ] Ticker de FII sem CNPJ no mapa vira status. Os demais seguem. Falha de parse mantém o cache e os eventos `snapshot`.
- [ ] Abrir a interface não dispara o download.
- [ ] Substituir o teste que hoje afirma que FII não dispara download de `eventual_fi`: o gesto padrão em rede móvel continua sem esse download; o gesto em Wi-Fi, ou o extrato, pode incluir documento de FII.
- [ ] Cripto continua sem RSS e sem documento CVM.

## 4. Tela

- [ ] Fato relevante, relatório, assembleia e o card de informe aparecem em Documentos, mais novos primeiro.
- [ ] O card mostra patrimônio, resultado e vacância com os campos da spec. A notificação não mostra esses números.
- [ ] Informe não abre navegador. Relatório, fato e assembleia abrem `LINK_ARQ`.
- [ ] Edital usa `DT_COMPTC`. `AGO` usa `DT_RECEB`.
- [ ] Filtrar a classe FII não mostra a frase de classe sem protocolo.
- [ ] Teste de widget: FII com documento de fixture lista a linha; Renda Fixa continua na frase de protocolo.

## 5. Verificação

- [ ] `flutter analyze` e `flutter test` limpos.
- [ ] `Snapshot.toJson()` segue sem evento.
- [ ] Conferir, num teste de cliente HTTP falso, que o pedido do extrato não contém CNPJ nem `positions`.
