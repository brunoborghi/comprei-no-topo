# Responsabilidades e ordem de integração

Plano de trabalho baseado no código de 17e17a8. VDR-01–07 fechados. Os donos abaixo são pacotes, sem presumir atribuição a pessoas. Somente documentação em 001. Cada transferência exige diff revisado contra main atual, CI verde e evidência do pacote. Não alterar APIs compartilhadas sem coordenar com o dono.

## VCX-002 · Estrutura, identidade e privacidade

- Exclusivos em lib/design_system/ — cnt_app_shell.dart, brand_mark.dart, cnt_theme.dart, layout.dart. Coordenar lib/theme.dart e cnt_icons.dart para tipografia, alvos e mapa Lucide. Entregar cabeçalho comum, título, voltar, marca com variante local apropriada, comando acessível com estado, foco, tooltip e área mínima de 48 dp. Testar também sidebar recolhida, rail, Mais, Eventos e detalhes. Evitar segunda marca e segundo comando.
- Dependência explícita em lib/main.dart @39,51–54 e lib/privacy_export.dart @156–198. Combinar a composição da raiz com INT-003 antes de editar fronteiras. Alternativa segura de integração é compartilhar a moldura neutra sem montar filhos financeiros. Não manter IndexedStack financeiro escondido. Preservar descarte de overlays e mensagens, destino lógico e intenção de notificação sem reexibir dados. Não remover a chave do MaterialApp sem proteção equivalente.
- Reutilizar AppState.setMasked, PrivacyGuard e confirmação de exportação. INT-002 controla preferência e persistência. Falha de leitura/gravação volta ao estado seguro. Nenhuma escrita em state, storage ou modelos. Transferir a remoção da ação local de Configurações ao dono de 005-G em mudança coordenada.
- Dono de test/vcx/header/ proposto. Coordenar test/privacy_test.dart @163–233 e adaptive_navigation_test.dart @129–217. Preservar sentinelas, ausência de séries, geometria e dados offstage. Distinguir tooltip seguro do cabeçalho de tooltip financeiro. Ensaiar alternância com modal aberto, reinício, Escape, foco e links combinados. Liberar apenas a interface de navegação a 004.

## VCX-003 · Componentes financeiros e galeria

- Após 002, exclusivos em lib/design_system/ — cnt_kpi_card, cnt_metric_pill, cnt_section_card, cnt_asset_logo, cnt_chart_container, cnt_micro_charts, cnt_empty_state e nova linha de ativo. Coordenar o barrel design_system.dart. Dono de lib/main_gallery.dart e test/vcx/components/ proposto. Preservar assinatura dos construtores existentes e logos offline com fallback.
- Receber somente apresentação permitida. Mostrar moeda, período, origem e cobertura, diferenciar zero comprovado, N/D, parcial, recebido, anunciado e estimado. Metodologia sob demanda com motivo de indisponibilidade visível. Neutralizar antes de formatar, construir séries, tooltips ou tabelas. Sem cálculos ou leitura direta de modelos na galeria.
- Demonstrar os estados nos dois temas, com números extensos, 200%, teclado e semântica. Validar contraste de linhas, eixos e seleção. Reaproveitar as cinco faixas por tema de income/heatmap.dart sem transferir o motor. Entregar API de filtros e ações como pontos de composição a 004.

## VCX-004 · Interação

- Após 003, exclusivos em lib/design_system/cnt_navigation.dart e componentes de filtros, abas, ações e seletores. Coordenar cnt_theme_selector.dart, barrel e galeria. Alterações em cnt_app_shell.dart apenas após transferência de 002. Editor em lib/pages/dashboard/editor.dart, sem tocar no esquema de layout. Testes propostos em test/vcx/interactions/.
- Entregar busca persistente na tela, resumo e contagem de filtros ativos, limpar, aplicar/cancelar, expansão adaptativa e abas com reflow. Garantir foco de retorno, teclado, Escape, alvos, rótulos e posição selecionada. Preservar tab=1–4, fallback, view=eventos, pilha, Mais e notificação Agenda/Documentos. Testar redimensionamento 599/600, 899/900, 1023/1024 e voltar. Não renumerar rotas.
- Editor deve preservar ordem, largura, duplicação e recuperação de layout, com alternativa a arrastar. Persistência em dashboard/layout.dart sob INT-002. Entregar exemplos integrados a 005.

## VCX-005 · Uma PR por destino

Após padrões integrados e CI dos contratos usados. Caminhos relativos a lib/pages/. Testes e goldens exclusivos por domínio. Separar ajustes de apresentação de lacunas de dados. Conferir as branches CNT na partida e fazer rebase preservando commits e testes, sem substituir o trabalho por cópia da main.

PR | Dono e arquivos | Dependências e aceite de execução
---|---|---
A VDR-01 | resumo.dart, dashboard/history.dart, test/dashboard | INT-002 layouts e INT-004 Focus. Preservar 11 widgets, todos os presets e personalização. Priorizar patrimônio, KPIs e alocação, com proveniência e cobertura.
B VDR-02 | carteira.dart, portfolio/, test/portfolio | Contratos CNT-007/009, INT-002 para preferências aplicáveis. Linha com nome, logo, ticker, saldo e retorno, detalhe e tabela completa com seleção de colunas. Validar FX indisponível.
C VDR-03 | intelligence.dart, intelligence/, rentab.dart, test/intelligence | INT-001 fluxos, 002 janela/benchmark e 004 referências. Quatro abas na entrada, histórico e gráfico acessível. Separar referência de retorno pessoal. Não inferir TWR/XIRR.
D VDR-04 | proventos.dart, income/, test/income | INT-002 bruto/líquido e escala, 001 se consumir renda transacional. Seis abas, matriz e detalhe com zero, N/D, parcial, totais fora da escala. Não duplicar Dividend.
E VDR-05 | lancamentos.dart, transactions/, test/transactions | Rebase CNT-012 e37c6bc. INT-001 mutações e cobertura, 003 prévia e confirmação de importação. Fluxos externos, custos, timeline e ação adaptativa.
F VDR-06 | eventos.dart, events/, test/events e eventos_page_test.dart | Rebase CNT-013 9c46277. INT-004 Focus e 002 para preferências. Agenda, documentos, notícias e Focus com calendário/lista, fontes, datas, detalhe e watchlist. Manter callbacks do Dashboard e rotas de 002/004.
G VDR-07 | config.dart, config_live.dart, settings/, test/settings | Rebase CNT-014 e3d1e0f. INT-002 preferências observáveis, 003 backup/restauração, 004 fontes. Oito categorias, busca, prévia e efeito após reinício. Sem comando concorrente de máscara.

Contratos consultados em df58d24, int-001-transactions.md a int-004-market-data.md. São planos em branches separadas. INT-001 e 004 podem avançar isolados. INT-002 após 001, INT-003 após 001/002. Reservar models, state, storage, analytics, history, privacy_export e market_data aos donos técnicos. Não alterar fórmulas, esquema, chaves, worker, projeções ou notificações nas PRs visuais.

## VCX-006 · Verificação e transferência

Dono de matriz, manifesto de evidências e relatório comparativo em OpenSpec. Coordenar suítes de integração e goldens com donos anteriores. Parear antes/depois na mesma massa e corte, SHA, SDK, alvo, viewport, escala, tema, rota e máscara. Registrar exceções por célula. Não regenerar goldens em lote. Comparar também galeria, filtros abertos, detalhes, overlay, notificação, recarga e voltar. Exigir 390/800/1440, ambos os temas, texto 100/200%, máscara on/off, vazio, parcial, N/D e zero, AA, 48 dp, foco, TalkBack, ausência de overflow e inspeção de semântica/exportações com sentinelas. Executar format, analyze, test, Web, Android DEV, aparelho real e OpenSpec strict. Vincular CI ao SHA, revisar visualmente a execução e enviar pendências a CNT-016. Nenhuma aceitação automática.
