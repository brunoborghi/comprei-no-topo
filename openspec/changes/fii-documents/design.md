# Desenho

De onde saem relatório gerencial, fato relevante e informe de FII, e como o arquivo de 39 MB não vira rotina nem no telefone nem no Worker gratuito. Medições em 13/12/2026.

## O que a CVM publica

Não existe, neste portal, um CSV só de FII em `/dados/FII/DOC/EVENTUAL/`. O caminho que o discovery anterior mediu continua sendo o de todos os fundos:

`https://dados.cvm.gov.br/dados/FI/DOC/EVENTUAL/DADOS/eventual_fi_2026.csv`

Em 13/12/2026: 39.207.410 bytes, 143.826 linhas, separador `;`, Latin-1, `Accept-Ranges: bytes`, `ETag` presente, `Last-Modified` em 12/12/2026, sem `Access-Control-Allow-Origin`. Cabeçalho real:

`TP_FUNDO_CLASSE`, `CNPJ_FUNDO_CLASSE`, `DENOM_SOCIAL`, `ID_SUBCLASSE`, `DT_COMPTC`, `DT_RECEB`, `TP_DOC`, `NM_ARQ`, `ID_DOC`, `LINK_ARQ`, `RESULTADO_AUDITORIA`.

O CNPJ vem pontuado (`00.000.000/0001-00`). O mapa e o filtro comparam 14 dígitos.

Contagem de `TP_FUNDO_CLASSE` nesse arquivo: FII 13.219, CLASSES - FII 773, CLASSES FIIM 159, e o resto é FIF, FIDC, FIP, FIAGRO e outros. Relatório gerencial e fato relevante de FII estão no tipo `FII`, não em `CLASSES - FII` (esse bloco, no arquivo medido, é anexo e apêndice).

`TP_DOC` que interessa, só nas linhas `FII`:

| `TP_DOC` | Linhas FII em 2026 até 13/12 | Vira |
| --- | --- | --- |
| `FATO RELEV` | 1.304 | `fato_relevante`, impacto alto |
| `RELAT GERENCIAL` | 3.855 | `relatorio_gerencial`, impacto médio |
| `EDITAL AGO` | 364 | `assembleia`, impacto alto, data em `DT_COMPTC` |
| `AGO` | 754 | `assembleia`, impacto alto, data em `DT_RECEB` |
| `REGUL FDO`, `AVISO MERCADO`, `AGE`, `DF ANUAL FII` e o resto | milhares | ficam de fora |

`LINK_ARQ` desses dois tipos aponta para `https://fnet.bmfbovespa.com.br/fnet/publico/downloadDocumento?id=…`. O app abre essa URL no toque, como já abre o RAD. O Worker não entra na allowlist da FNET e não baixa PDF.

O informe mensal **não está** nesse CSV. É outro conjunto, o que o discovery anterior já separava:

`https://dados.cvm.gov.br/dados/FII/DOC/INF_MENSAL/DADOS/inf_mensal_fii_2026.zip`

1.449.165 bytes em 13/12/2026, `Last-Modified` em 12/12. Dentro, três CSV de indicador (geral, ativo/passivo, complemento), na casa de vários MB descompactados, com `CNPJ_Fundo_Classe`, `Data_Referencia` e `Versao`. Isso não é fato relevante e não tem link de PDF. Vira um card `informe_mensal` no segmento Documentos, impacto `info`, origem `cvm-fii-informe`, sem `documentUrl`. A data é a competência (`Data_Referencia`). Se houver mais de uma `Versao` para o mesmo CNPJ e a mesma competência, fica a maior. O ZIP mensal tem `Patrimonio_Liquido` no complemento e não tem coluna de resultado líquido nem de vacância. Resultado e vacância estão no informe trimestral (`Resultado_Trimestral_Liquido_Financeiro` e, por imóvel, `Percentual_Vacancia`). O card usa esses campos, como a spec descreve, até a pergunta em aberto mudar a fonte. O ZIP trimestral de 2026 tinha 2.206.360 bytes em 13/12/2026 e segue a mesma regra de rede do mensal. Os números do card não entram na notificação.

## Por que o Worker gratuito não filtra os 39 MB

O Workers Free corta a invocação em 10 ms de CPU (documentação da Cloudflare em 13/12/2026). O cron do plano gratuito tem o mesmo teto. Varrer 39 MB, ou os 18 MB do IPE, estoura. O change `web-live-proxy` por isso só repassa o ZIP do IPE. Para FII, repassar 39 MB ao navegador seria o problema de volta, agora no celular do site.

O corte pesado roda **uma vez, para o mercado inteiro, sem carteira nenhuma**:

1. `tool/fetch_fii_extract.py`, no mesmo espírito de `tool/fetch_issuer_map.py`, baixa `eventual_fi_AAAA.csv`, fica com `TP_FUNDO_CLASSE == FII` e `TP_DOC` em `FATO RELEV` e `RELAT GERENCIAL`, e grava um JSON público. Ordem de grandeza: cerca de 5 mil linhas, bem abaixo de 39 MB.
2. O mesmo tool, ou um passo ao lado, lê o ZIP do informe e grava uma linha por CNPJ e competência.
3. Quem roda é a máquina de quem mantém o app, ou um workflow futuro. Não é o telefone e não é a invocação do Worker.
4. O JSON entra como asset estático do Worker (`GET /v1/fii-extract`) ou, se a URL do Worker estiver vazia no Android, não existe e vale o fallback abaixo.

O pedido do extrato não aceita `cnpj` nem `ticker`. Cache pela URL do artefato. `Cache-Control` público, porque o arquivo não é de uma carteira. O app baixa o extrato e fica só com os CNPJs dos FIIs ativos. Quantidade e preço não saem do aparelho.

Se o Bruno preferir o plano pago para filtrar por CNPJ dentro do pedido, a spec muda antes do código. O padrão escrito aqui é o extrato público mais filtro local.

## Mapa ticker → CNPJ

Bruno pediu que o app baixe `cad_fi.csv` (~18 MB, 46.799 linhas em 13/12/2026) para resolver ticker → CNPJ. Esse arquivo não tem coluna de ticker. A classe FII em "EM FUNCIONAMENTO NORMAL" tem 7 fundos. Os FIIs da demo não se resolvem por lá. O cadastro vivo é `registro_fundo_classe.zip` (~7 MB), com `CNPJ_Classe` e `Denominacao_Social`, também sem ticker. "Renda urbana" aparece em vários fundos ao mesmo tempo, então casar o nome da posição com a denominação cola o CNPJ errado.

Até a pergunta em aberto mudar isto, a spec faz as duas metades:

- O tool estende `assets/issuer_map.json` com ticker de FII, CNPJ e nome curto, a partir do catálogo público da B3 e do registro da CVM. Sem quantidade e sem preço. É o índice. Ticker ausente fica no status.
- O app baixa `registro_fundo_classe.zip` para atualizar situação e CNPJ dos tickers que o mapa já tem. Não adivinha. Android: só Wi-Fi no gesto padrão, condicional, no máximo a cada 7 dias fora do botão, com "Baixar agora nos dados móveis". Web com Worker: `GET /v1/registro-fundo` repassa o ZIP, sem CNPJ na query e sem parse no Worker. Web sem Worker: usa o mapa embarcado e não baixa o cadastro. Parse fora da isolate de UI. Depois do parse, guarda o mapa pequeno.

## Datas, dedup e tela

| Campo no CSV | No evento |
| --- | --- |
| `DT_RECEB` | `occursOn` de fato relevante, de relatório e de `AGO`. É o dia em que o mercado pôde ler |
| `DT_COMPTC` de `EDITAL AGO` | `occursOn` do edital. No arquivo medido, essa data é a da reunião e pode ser posterior ao recebimento |
| `DT_COMPTC` | Vai no título ("competência MM/AAAA"). Se `DT_RECEB` vier vazio, também serve de data |
| `Data_Referencia` do informe | `occursOn` do informe, competência, não "chegou hoje" |
| `LINK_ARQ` | `documentUrl` de fato e de relatório. Informe fica com URL vazia |
| `TP_DOC` | o `eventType` da tabela acima |

Origem `cvm-fii` para fato e relatório, `cvm-fii-informe` para o informe. Dedup igual ao resto da agenda: ticker, tipo, data e URL (ou título, se a URL for vazia).

O segmento Documentos lista `cvm-ipe`, `cvm-fii`, `cvm-fii-informe` e documento de demo. O informe é card (patrimônio, resultado, vacância). Fato, relatório e assembleia continuam linha. Na Agenda, o informe aparece como linha compacta, sem os três números, para a agenda não virar planilha. Competência no dia 1º cai em Recentes enquanto estiver nos 14 dias; não é evento futuro. Fato com recebimento futuro, se um dia aparecer, entra em Próximos.

FII sai de `noCvmProtocolClasses`. Renda Fixa, Previdência, Tesouro e Cripto permanecem, com o texto do change `empty-state-humor` quando os dois forem implementados. Até lá, a frase atual de "não é falha de rede" continua para essas quatro.

Fixture da demo: títulos fictícios, tickers de FII que `assets/initial_snapshot.json` já tem, `source` de demonstração. Sem linha real do CSV da CVM no Git.

## Quem baixa o quê

| Situação | CSV de 39 MB | Extrato | Informe ZIP de 1,4 MB |
| --- | --- | --- | --- |
| Web, URL do Worker vazia | não | não | não. Demo ou cache, status literal |
| Web, URL preenchida | não | sim, `GET /v1/fii-extract`, sem CNPJ | não precisa: o informe já está no extrato |
| Android, URL preenchida | não | sim | não precisa |
| Android, URL vazia, Wi-Fi | sim, condicional, se o ETag mudou | — | sim, condicional. 1,4 MB também pode ir na rede móvel |
| Android, URL vazia, rede móvel | não, no gesto padrão | — | sim |
| Abrir o app | não | não | não |

Pedido condicional: guardar `ETag` / `Last-Modified`. 304 mantém o JSON pequeno já filtrado e não reabre o CSV. O botão de atualizar ignora o TTL de "uma vez por dia", mas não ignora o 304. Um controle separado, "Baixar agora nos dados móveis", existe para o CSV grande e não é o comportamento do botão principal nem do trabalho de aviso.

Parse do CSV, quando o fallback Android rodar, fica fora da isolate de UI. O arquivo cru pode ficar em cache de disco até o ETag mudar; a agenda guarda só as linhas dos FIIs ativos. Ano corrente por padrão. Ano anterior só se o usuário pedir passados que o cache não tem, no mesmo espírito do IPE.

TTL de checagem do extrato ou do condicional: 24 h para o trabalho agendado do change `android-event-notifications`. O botão ignora esse TTL e ainda assim manda `If-None-Match`.

Fato relevante de FII entra no canal `cvm_fatos` quando os avisos existirem. Relatório e informe só entram no resumo de "Outros documentos". Este change não cria o aviso; só classifica o evento de um jeito que o aviso já entende.

## Falha

Coluna obrigatória ausente no extrato ou no CSV: falha de parse, cache anterior permanece, status literal. Não zera a agenda. Proventos de origem `snapshot` não saem porque o lote de FII falhou. Ticker sem CNPJ: uma frase no status, os outros FIIs seguem.

## Convívio com os changes irmãos

- `web-live-proxy` é quem cria o Worker. Este change só acrescenta `GET /v1/fii-extract` estático, sem alargar a allowlist de origem para a FNET. Sem o Worker, a Web fica no cache.
- `android-event-notifications` não baixa os 39 MB em rede móvel. Usa o extrato quando a URL existe.
- `empty-state-humor` põe humor no vazio de documento e a instrução num botão "Atualizar documentos". A falha desse botão continua com status literal.

## Decisões do Bruno

Registradas em 13/12/2026.

1. **Onde os 39 MB são filtrados.** Tool gera o extrato público. O app filtra os CNPJs. Sem Worker, o Android baixa o CSV só em Wi-Fi, com pedido condicional.
2. **Tipos.** `FATO RELEV`, `RELAT GERENCIAL`, informe mensal, `AGO` e `EDITAL AGO`. Regulamento, aviso, `AGE` e demonstração anual ficam de fora. Edital usa `DT_COMPTC`. Ata usa `DT_RECEB`. Os dois viram `assembleia`.
3. **Informe.** Card em Documentos com patrimônio, resultado e vacância. A fonte de cada número está na pergunta 2, porque o ZIP mensal não tem os três.
4. **Rede.** Os 39 MB só em Wi-Fi. O informe mensal (1,4 MB) e o trimestral (2,2 MB) podem ir em qualquer rede. Existe "Baixar agora nos dados móveis" para o arquivo grande, fora do gesto padrão e fora do aviso.
5. **CNPJ.** O app baixa um cadastro da CVM. O arquivo nomeado não resolve ticker; a pergunta 1 trava o ajuste. Wi-Fi, cache de 7 dias, pedido condicional e repasse pelo Worker já estão na spec do caminho recomendado.

## Perguntas abertas para o Bruno

### 1. O `cad_fi.csv` não tem ticker. Qual arquivo o app baixa?

Medido em 13/12/2026. `cad_fi.csv` tem 46.799 linhas, sem coluna de ticker, e só 7 FIIs em "EM FUNCIONAMENTO NORMAL". Os tickers da demo não saem desse arquivo. O cadastro vivo é `registro_fundo_classe.zip` (~7 MB), também sem ticker, com `CNPJ_Classe` e `Denominacao_Social`. Vários fundos compartilham "renda urbana". Casar o nome da posição com a denominação gruda o CNPJ errado.

- **A — Recomendado.** O app baixa `registro_fundo_classe.zip`, não o `cad_fi.csv`. O ticker vem de `assets/issuer_map.json`, gerado pelo tool (B3 × CVM), sem quantidade e sem preço. O download só atualiza CNPJ e situação dos tickers que o mapa já tem. Nome ambíguo não vira CNPJ. Na Web, o Worker repassa o ZIP; sem Worker, vale o mapa embarcado.
- **B.** O app baixa o `cad_fi.csv`, como o pedido literal, e casa o nome. A demo fica quase toda sem documento de FII.
- **C.** O app baixa o registro vivo e casa o nome, sem mapa embarcado. "Renda urbana" ambígua fica de fora; o resto depende de o nome da posição ser único.

**Recomendação:** A. É o único jeito de o telefone baixar dado da CVM, como você pediu, e ainda assim saber que HGRU11 é um CNPJ só. B obedece o nome do arquivo e não resolve a carteira. C evita o mapa e erra quando dois fundos têm o mesmo apelido.

### 2. De qual arquivo saem resultado e vacância?

O card que você pediu tem três números. No ZIP mensal só existe o patrimônio (`Patrimonio_Liquido`, no complemento). Não há coluna de resultado líquido nem de vacância. O trimestral tem `Resultado_Trimestral_Liquido_Financeiro` e, por imóvel, `Percentual_Vacancia`. Fundo de papel, sem imóvel, não tem vacância.

- **A — Recomendado.** Patrimônio do mensal. Resultado e vacância do trimestral (ZIP de cerca de 2 MB, mesma rede do mensal). Vacância é a média dos imóveis; sem imóvel, "não se aplica". Sem o trimestral ainda lido, resultado e vacância mostram "—". O rótulo do resultado diz que é do trimestre.
- **B.** Só o mensal: patrimônio, rentabilidade efetiva do mês e dividend yield. Sem vacância e sem resultado contábil.
- **C.** Os três rótulos no card, e resultado e vacância ficam "—" até um change futuro escolher a fonte.

**Recomendação:** A. Entrega os três números que você nomeou, com o rótulo honesto de onde cada um veio. B cabe num arquivo só e troca "resultado" e "vacância" por outras colunas. C deixa o card vazio em dois terços.
