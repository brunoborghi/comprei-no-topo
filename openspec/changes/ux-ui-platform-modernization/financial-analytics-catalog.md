# CNT Financial Analytics Catalog v1.0 — proposta para homologação
2026-12-14. Direção avançada aprovada; fórmulas, fases e contratos abaixo propostos. Inventariar domínio real antes implementar. P0/P1/P2 indicam ordem candidata, não disponibilidade comprovada.
## Contrato comum
ID estável, versão fórmula, unidade, moeda, período, asOf, fonte, cobertura, premissas, status (válido, parcial, indisponível, desatualizado, estimado), motivo, dependências. Cálculo local puro, precisão decimal e arredondamento na apresentação; calendário e FX coerentes; sem extrapolar lacunas. Zero somente com cobertura confirmada. Privacy Guard antes render/export; não enviar carteira. Testes sintéticos e reconciliação com cálculos existentes.
## P0 — patrimônio, renda e fluxos
| ID | Indicador | Fórmula/entrada | Visual |
|---|---|---|---|
| NAV | Patrimônio | soma valores de mercado em moeda base, incluir caixa somente se registrado | KPI/linha |
| COST | Custo posição | quantidade x custo médio ajustado | tabela |
| PNL_U | Resultado não realizado | valor mercado menos custo remanescente | barras |
| PNL_R | Resultado realizado | receita líquida venda menos custo baixado | waterfall |
| FLOW | Aporte líquido | entradas externas menos saídas externas; compras/vendas internas não são aportes | barras/matriz |
| WEIGHT | Peso | valor ativo / patrimônio positivo | donut |
| TARGET | Desvio meta | peso menos meta em pontos percentuais | barras divergentes |
| TOP | Concentração top N | soma maiores pesos | tabela |
| HHI | Concentração HHI | soma quadrados pesos, universo explícito | KPI |
| FX | Exposição moeda | pesos por moeda de denominação; não confundir com exposição econômica indireta | barras |
| INC | Renda recebida | soma pagamentos efetivos líquidos, bruto separado | KPI/matriz ativo x mês |
| INC_PENDING | Renda anunciada | pagamentos elegíveis pendentes, deduplicados | calendário |
| INC_AVG | Média mensal | renda / meses completos cobertos | KPI |
| INC_GROWTH | Crescimento | renda período / renda período equivalente anterior - 1; base positiva | linha |
| DY | DY 12M | provento por unidade ajustado 12M / preço válido | tabela |
| YOC | YoC 12M | provento por unidade ajustado 12M / custo médio unitário atual positivo | tabela |
| DY_PORT | DY carteira | soma quantidade atual x provento unitário 12M / valor mercado universo elegível; cobertura explícita | KPI |
| YOC_PORT | YoC carteira | mesmo numerador / custo remanescente elegível; não média simples | KPI |
| INC_SHARE | Concentração renda | renda ativo / renda total positiva | barras |
| FEES | Custos | soma taxas e tributos registrados, separados | tabela |
## P1 — desempenho e risco
| ID | Indicador | Fórmula/entrada | Visual |
|---|---|---|---|
| TWR | Retorno ponderado tempo | produto (1+r subperíodo)-1, avaliações antes/depois fluxos externos | linha/matriz mensal |
| XIRR | Retorno ponderado dinheiro | raiz de soma CF/(1+r)^(dias/365)=0, sinais investidor e valor terminal; detectar ausência/múltiplas raízes | KPI |
| REAL | Retorno real | (1+retorno nominal)/(1+IPCA)-1, mesmo intervalo | linha |
| BENCH | Excesso benchmark | retorno carteira menos retorno benchmark comparável, pp; distinguir índice preço/total | linha |
| DD | Drawdown | índice retorno / máximo anterior -1 | área |
| MDD | Drawdown máximo | mínimo DD | KPI |
| VOL | Volatilidade | desvio padrão amostral retornos diários x sqrt(252), calendário explícito | linha |
| CORR | Correlação | Pearson retornos alinhados, pares suficientes, variância positiva | matriz |
| BETA | Beta | cov(retorno, benchmark)/var(benchmark) | tabela |
| SHARPE | Sharpe | média excesso diário / desvio excesso x sqrt(252), taxa livre risco alinhada | KPI |
| CONTRIB | Contribuição | peso inicial x retorno subperíodo, linking documentado e residual reconciliado | waterfall |
## P2 — cenários
INC_FORECAST: quantidade elegível x premissa unitária por período, separar anunciado e estimado, excluir sobreposição; cenário conservador/base/otimista sem promessa. FX_STRESS: reavaliar exposição direta com choque cambial isolado, não previsão. GOAL: simulação patrimônio/renda com aporte, taxa e horizonte explícitos; nominal/real separados. Sensibilidade juros somente com duration/contratos confiáveis. Focus não é previsão de retorno.
## Requisitos e testes
P0 depende posições, operações, proventos, preços e FX; P1 exige snapshots/fluxos/series reais suficientes e ajustadas, sem preencher histórico fictício. Propor mínimo 60 retornos pareados para risco, validar metodologia; janelas 1/3/6/12 meses e total conforme cobertura. Testar aporte sem ganho, venda parcial, split, provento, FX, denominador zero, lacuna, múltiplas raízes, duplicidade, máscara e consistência export. Exemplo: 100 unidades custo 20 preço 25 provento 2/unidade => DY 8%, YoC 10%, PNL_U 500. Matriz distingue zero e indisponível. Não tratar retorno de preço como retorno total.
## Focus
Fonte oficial https://www.bcb.gov.br/controleinflacao/relatoriofocus e https://www.bcb.gov.br/controleinflacao/expectativasmercado consultadas 2026-12-14. Medianas de expectativas de mercado, não previsões BCB. Proposta: adaptador dados abertos BCB, validar endpoint/schema e equivalência relatório semanal; guardar data referência/publicação/coleta, indicador, horizonte, unidade, mediana, amostra quando disponível; revisões 1/4 semanas com mesma referência e horizonte; cache público, offline com data, sem carteira na requisição. Agenda publicação, Documentos link original, painel macro IPCA/PIB/Selic/câmbio e histórico de revisões; não confundir Selic fim de ano com taxa média nem expectativa IPCA com inflação realizada.
## Configurações — HFS-01 proposta
Aparência (sistema/claro/escuro, densidade, movimento reduzido); privacidade (máscara persistente, exportação mascarada/real confirmada); análise (benchmark, janela, bruto/líquido, metodologia visível, moeda base BRL inicialmente); dados (status fontes, última atualização, Focus, Worker configuração existente com token oculto); backup local (prévia restauração, conflitos sem sobrescrever, confirmação); layouts (presets e personalizados); acessibilidade e sobre (versão, licenças, diagnósticos sem dados sensíveis). Sem sync/auth/telemetria novos. Não criar automação. Alterações de metodologia não reescrevem snapshots. Homologação visual e reconciliação baseline obrigatórias.

## Homologação de direção — 2026-12-14
Mantenedor aprovou catálogo completo P0/P1/P2, Focus integrado Dashboard/Agenda/Documentos/Inteligência, consolidação BRL preservando moedas originais, metodologias versionadas e consultáveis, preferências avançadas e direção HFS-01, sem ajustes adicionais. Fórmulas continuam sujeitas a validação técnica, cobertura e reconciliação. Revisão visual integral obrigatória.

## Refinamento visual de renda — candidato HFR-03 (2026-12-14)
Matriz ativo x mês de pagamentos efetivos, agregação por classe/ano quando disponível; total por linha/coluna e cobertura. Escala sequencial de cinco faixas positivas proporcionais ao máximo do recorte (totais excluídos), zero neutro e indisponível distinto; escala por linha opcional rotulada, não comparável entre linhas. Ajustes negativos exigem escala divergente ou indicação separada. Seleção de célula mostra pagamentos e origem; filtros de período/classe/bruto-líquido consistentes; não confundir renda efetiva com renda anual de referência de posições atuais. Máscara suprime valores e geometria. Propostas adicionais: regularidade de pagamentos, concentração de renda e progresso de meta configurável, sujeitos a cobertura e metodologia. Não aprovados ainda.

## Homologação de refinamento — 2026-12-14
Aprovados HFR-03, heatmap e profundidade adicional: DY/YoC, crescimento YoY, CAGR renda, regularidade, concentração, renda acumulada, recuperação de capital, renda real, cobertura meta, sazonalidade e projeção anual. Fórmulas adicionais, denominadores, cobertura, fases e testes ainda precisam de validação; não inferir dados ausentes. HFS-03 aprovado. Componentes reutilizáveis propostos: Heatmap, Comparative Chart, Financial Data Grid, Goal Tracker, Financial Calendar, Analytical Drilldown, Methodology Inspector; consumir Analytics Engine e Privacy Guard.
