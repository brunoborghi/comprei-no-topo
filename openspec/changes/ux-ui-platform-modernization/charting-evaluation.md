# Avaliação documental de motores gráficos — 2026-12-14
Contexto: Flutter Web/Android; pubspec declara fl_chart ^1.3.2. Avaliação apresentada e direção aprovada pelo mantenedor nesta conversa. Não houve benchmark nem verificação independente de versões atuais nesta etapa.
| Critério | FL Chart | Syncfusion | ECharts | Graphic |
|---|---|---|---|---|
| Licença | MIT | Comercial/Community condicional | Apache-2.0 | MIT |
| Integração | Flutter | Flutter | JS/bridge | Flutter |
| Personalização | Alta | Alta | Muito alta | Muito alta |
| Financeiro | Boa | Excelente | Excelente | Composição |
| Interação | Boa | Excelente | Excelente | Alta |
| Acessibilidade | Complementar | Validar | ARIA disponível | Complementar |
| Migração | Baixa | Média | Alta | Média/alta |
| Desempenho | A medir | A medir | A medir | A medir |
Notas qualitativas propostas (1–5), não medições; pesos e notas na ordem FL Chart/Syncfusion/ECharts/Graphic:
| Critério | Peso | Notas |
|---|---:|---|
| Integração |20|5/5/2/5|
| Licença |15|5/2/5/5|
| Capacidade analítica |20|4/5/5/4|
| Personalização |15|5/5/5/5|
| Interatividade |10|4/5/5/4|
| Acessibilidade |10|3/4/4/3|
| Migração |10|5/3/2/2|
Pontuação ponderada: 90, 85, 80, 84 respectivamente. Revalidar notas com evidências; desempenho excluído da pontuação.
Referências para conferência: https://pub.dev/packages/fl_chart ; https://pub.dev/packages/graphic ; https://pub.dev/packages/syncfusion_flutter_charts ; https://echarts.apache.org/en/index.html . Conferir licença da versão efetivamente resolvida e dependências transitivas; não presumir elegibilidade Community. Syncfusion e ECharts fora da POC aprovada.
## POC aprovada
FL Chart versus Graphic, dados sintéticos idênticos, builds profile/release Web e Android DEV, versões fixadas, dispositivo/browser/renderizador documentados, baseline atual, aquecimento e repetições. 365, 3650 e 50000 pontos por série; 4, 8, 12 gráficos simultâneos. Medir P50/P95, frames, memória após ciclos, tamanho build, primeira renderização, seleção, zoom/pan, resize, offline, teclado/TalkBack, máscara e regressão de valores. Metas iniciais propostas: frame P95 <=16,7 ms Android 60Hz durante interação; gráfico leve P95 <=200 ms; seleção P95 <=100 ms; sem crescimento contínuo de memória; zero exposição financeira. Não são resultados nem gates numéricos definitivos. Registrar metodologia, resultados brutos e limitações; justificar qualquer redução de pontos preservando extremos, registros originais e cálculos. Não usar dados reais. Não adicionar dependência experimental ao runtime definitivo.
