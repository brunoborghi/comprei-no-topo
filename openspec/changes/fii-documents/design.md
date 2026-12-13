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
| `REGUL FDO`, `AVISO MERCADO`, `AGO`, `EDITAL AGO`, `DF ANUAL FII` e o resto | milhares | ficam de fora nesta versão |

`LINK_ARQ` desses dois tipos aponta para `https://fnet.bmfbovespa.com.br/fnet/publico/downloadDocumento?id=…`. O app abre essa URL no toque, como já abre o RAD. O Worker não entra na allowlist da FNET e não baixa PDF.

O informe mensal **não está** nesse CSV. É outro conjunto, o que o discovery anterior já separava:

`https://dados.cvm.gov.br/dados/FII/DOC/INF_MENSAL/DADOS/inf_mensal_fii_2026.zip`

1.449.165 bytes em 13/12/2026, `Last-Modified` em 12/12. Dentro, três CSV de indicador (geral, ativo/passivo, complemento), na casa de vários MB descompactados, com `CNPJ_Fundo_Classe`, `Data_Referencia` e `Versao`. Isso não é fato relevante e não tem link de PDF. Vira uma linha `informe_mensal`, impacto `info`, origem `cvm-fii-informe`, sem `documentUrl`. A data da linha é a competência (`Data_Referencia`). O título leva o mês. Se houver mais de uma `Versao` para o mesmo CNPJ e a mesma competência, fica a maior. Informe trimestral e anual ficam de fora.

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

`assets/issuer_map.json` hoje cobre ações BR da demo, a partir de `cad_cia_aberta.csv` e da B3. FII não está nesse cadastro de companhia. O gerador, ainda em `tool/`, passa a resolver FII listado: catálogo público da B3 (ticker e nome) com o cadastro de fundos `cad_fi.csv` (~18 MB) ou `registro_fundo_classe.zip` (~7 MB), **no tool, não no app**. O JSON versionado continua pequeno: ticker, raiz, CNPJ em 14 dígitos, nome curto. Sem quantidade e sem preço. Ticker de FII ausente no mapa entra na frase de status, e o resto da agenda segue. O mesmo critério que a ação BR sem código CVM já usa.

## Datas, dedup e tela

| Campo no CSV | No evento |
| --- | --- |
| `DT_RECEB` | `occursOn` de fato relevante e de relatório. É o dia em que o mercado pôde ler |
| `DT_COMPTC` | Vai no título ("competência MM/AAAA"). Se `DT_RECEB` vier vazio, também serve de data |
| `Data_Referencia` do informe | `occursOn` do informe, competência, não "chegou hoje" |
| `LINK_ARQ` | `documentUrl` de fato e de relatório. Informe fica com URL vazia |
| `TP_DOC` | o `eventType` da tabela acima |

Origem `cvm-fii` para fato e relatório, `cvm-fii-informe` para o informe. Dedup igual ao resto da agenda: ticker, tipo, data e URL (ou título, se a URL for vazia).

O segmento Documentos, que hoje só lista `cvm-ipe` e documento de demo, passa a listar também `cvm-fii` e `cvm-fii-informe`. Na Agenda, o informe e o relatório obedecem a Próximos e Recentes como qualquer outro evento. Competência no dia 1º cai em Recentes enquanto estiver nos 14 dias; não é evento futuro. Fato com recebimento futuro, se um dia aparecer, entra em Próximos.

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
- `empty-state-humor` escreve o tom do vazio. O subtítulo de "nenhum documento em cache" continua literal e passa a mencionar o extrato na Web quando a URL falta. Os dois textos se somam: título e humor naquele change, instrução de como obter o arquivo neste, se os dois tocarem a mesma frase. Na implementação, a instrução literal vence a segunda linha.

## Perguntas abertas para o Bruno

### 1. Onde os 39 MB são filtrados?

O plano gratuito do Worker não parseia esse arquivo. A escolha muda se o seu CNPJ sai do aparelho e se a Web funciona sem você pagar a Cloudflare.

- **A — Recomendado.** Um tool (e, se você quiser depois, um workflow) gera um extrato público só com fato relevante, relatório gerencial e informe, de todos os FIIs. O Worker entrega esse arquivo com CORS. O app filtra os CNPJs localmente. O pedido não leva a carteira. No Android, sem Worker, o fallback é o CSV condicional só em Wi-Fi.
- **B.** Plano pago da Cloudflare (a partir de US$ 5 por mês). O Worker baixa o CSV e filtra pelos CNPJs que o app enviar. O Worker passa a ver quais FIIs você tem.
- **C.** Só o Android baixa os 39 MB em Wi-Fi. A Web não mostra documento de FII enquanto não existir extrato.
- **D.** Os 39 MB descem em qualquer rede, na Web e no Android, em toda atualização.

**Recomendação:** A. É de graça, o CNPJ não sai do aparelho, e a Web deixa de depender de um CSV de 39 MB. D é o caminho que o discovery anterior já tinha descartado. B só faz sentido se você quiser filtro no servidor e aceitar que o Worker veja a lista de FIIs.

### 2. Quais tipos entram na primeira versão?

O CSV tem mais do que os três que você nomeou. Assembleia e regulamento também estão lá.

- **A — Recomendado.** `FATO RELEV`, `RELAT GERENCIAL` e o informe mensal do ZIP próprio. Regulamento, aviso ao mercado, ata, edital e demonstração anual ficam de fora.
- **B.** Os três, mais `AGO` e `EDITAL AGO`, mapeados para `assembleia`.
- **C.** Todo `TP_DOC` de fundo do tipo FII, inclusive regulamento.
- **D.** Só fato relevante. Relatório e informe ficam para outro change.

**Recomendação:** A. É o conjunto que você pediu. C enche a agenda de regulamento (quase 3 mil linhas de FII no arquivo medido). B é um acréscimo pequeno se a assembleia do fundo for tão importante quanto a da ação; dá para somar antes do código se você disser que sim.

### 3. O informe mensal aparece como o quê?

O ZIP é tabela de indicador (caixa, imóvel, passivo), não um PDF de relatório.

- **A — Recomendado.** Uma linha "Informe mensal · competência MM/AAAA", sem URL, sem vacância e sem patrimônio. Impacto `info`. Não é fato relevante.
- **B.** Um cartão com alguns indicadores (patrimônio, resultado, vacância) por FII.
- **C.** Nenhuma linha na agenda. Só uma frase de status "informe de MM/AAAA disponível".
- **D.** Tratar o informe como `fato_relevante`.

**Recomendação:** A. Marca que o informe existe, que era o buraco, sem transformar o app num terminal de indicadores. D contradiz o discovery anterior e mistura rotina mensal com fato relevante. B é outra tela.

### 4. Quando o Android pode baixar o arquivo grande?

Vale para o fallback sem extrato. Com extrato, o aparelho baixa só o JSON pequeno e esta pergunta não aperta.

- **A — Recomendado.** Os 39 MB só em Wi-Fi, com pedido condicional. O informe de 1,4 MB, se ainda vier solto, pode ir em qualquer rede. Um controle explícito "Baixar agora nos dados móveis" existe e não é o padrão do botão Atualizar nem do aviso.
- **B.** CSV e informe só em Wi-Fi. Sem exceção.
- **C.** Qualquer rede, inclusive a do trabalho de aviso de madrugada.
- **D.** Nunca baixar os 39 MB no aparelho. Sem extrato, o Android também fica sem documento de FII.

**Recomendação:** A. Um arquivo de 39 MB em 4G, repetido, é o custo que este change existe para evitar. O controle explícito cobre o dia em que você está fora de casa e quer o fato mesmo assim. D deixa o telefone dependente do Worker para uma coisa que o Android já consegue fazer direto na CVM.

### 5. De onde sai o CNPJ do FII?

O mapa atual não tem FII. Sem CNPJ o filtro não acha a linha.

- **A — Recomendado.** O tool junta o catálogo público da B3 com o cadastro de fundos da CVM e versiona ticker, CNPJ e nome curto. O app não baixa o cadastro de 18 MB. Ticker sem linha vira status, não falha geral.
- **B.** Você cola o CNPJ de cada FII em Config.
- **C.** O app baixa `cad_fi.csv` no telefone na primeira atualização.

**Recomendação:** A. É o mesmo desenho do mapa de ação, dado público, sem quantidade. B pede um cadastro manual a cada FII novo. C leva outros 18 MB para o aparelho à toa.
