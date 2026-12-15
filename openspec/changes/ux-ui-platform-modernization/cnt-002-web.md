# CNT-002 — POC Web de FL Chart e Graphic

**Decisão provisória** — Manter FL Chart no produto. O ensaio mede linhas em uma POC de desenvolvimento, sem adoção de biblioteca, decisão definitiva ou alteração de renderização do app. O ADR final depende da revisão de Android, acessibilidade, licenças e resultados pelo mantenedor.

## Base e execução

- Main integrada em 4d26462. Implementação da POC em 675c5b9. Flutter 3.50.3 / Dart 3.14.3, Linux x86_64, Chromium 156.0.8078.79 headless, 1440×960, DPR 1, CanvasKit local com SwiftShader habilitado. Ambiente compartilhado com cota de duas CPUs. Medição em 15/12/2026 UTC. Resultados de laboratório sujeitos a variação de carga.
- [Comandos e desenho do coletor](../../../tool/chart_bench/README.md). Build Web release com ambos os motores no mesmo binário. main.dart.js com 2.026.452 bytes e diretório com 41.762.618 bytes sem compressão. Esses tamanhos não isolam o custo individual de cada biblioteca. Não houve instalação do Graphic na aplicação.
- [Inventário do produto](cnt-001-baseline.md) — FL Chart já atende linhas de patrimônio e referência, sparkline em KPI, pizza de alocação e barras de renda. A matriz de renda e os pontos observados no histórico têm desenho próprio. Usamos a versão do motor atual como controle em condições iguais, sem misturar o custo das páginas do app.
- [Dados brutos JSONL](cnt-002-web.jsonl). Uma inicialização do navegador com origens externas bloqueadas e service workers desligados. A ordem dos motores alterna por combinação. Cada combinação descarta uma volta de aquecimento e mede 20 ciclos completos. A massa é criada antes do cronômetro e compartilhada entre os motores. Não houve consultas financeiras.

## O que foi medido

Em cada ciclo a grade começa mascarada e sem widgets de gráfico. A sequência exibe todos os gráficos simultaneamente, seleciona o ponto central na fonte original, limita a janela à metade a partir de 1/4 da série, desloca o início para 1/3, reduz a largura da grade a 74% e remove os gráficos. A seleção usa cursor comum, zoom e pan ajustam o domínio antes da adaptação. Não são interações nativas de cada biblioteca. A abertura mede a primeira montagem da grade após a máscara, sem incluir download nem inicialização do Flutter.

As linhas usam a mesma escala vertical, espessura e dimensões, sem animação, pontos individuais, eixos ou legenda. Os dados completos têm 365, 3.650 ou 50.000 pontos por série. Quando a janela excede 1.026 observações, preservamos a primeira, a última e os dois extremos por cada um de 512 intervalos em ordem cronológica. A projeção custa uma varredura da janela em cada exibição, zoom e pan, incluída nas latências. Assim uma coluna visível não precisa receber centenas de pontos. O cursor consulta os registros originais e os cálculos da carteira não são usados. O resultado de 50 mil mede processamento e projeção de 50 mil, não desenho de 50 mil vértices.

Latências em ms como P50 / P95 por posto mais próximo. O relógio começa antes da atualização de estado e vai até endOfFrame, incluindo espera do agendador. Não comprova que o pixel foi apresentado. RAF indica cadência do navegador por intervalos entre callbacks no ciclo, não tempo exclusivo de GPU nem frames Android. Cada operação pode sofrer influência do frame anterior. Heap é a memória JS usada após coleta forçada via Chrome DevTools no intervalo mascarado de 450 ms ao fim de cada caso. Exclui memória gráfica e não equivale a PSS. A progressão de N e quantidade de gráficos altera a massa retida, logo uma tendência crescente isolada não comprova vazamento.

| Motor | N | Gráficos | Exibir | Selecionar | Zoom | Pan | Resize | Ocultar | RAF | Heap MiB |
|---|---|---|---|---|---|---|---|---|---|---|
| flChart | 365 | 4 | 13.5 / 19.8 | 20.0 / 23.5 | 18.2 / 20.8 | 19.2 / 22.7 | 18.1 / 20.0 | 16.4 / 20.5 | 18.2 / 25.1 | 10.7 |
| graphic | 365 | 4 | 15.3 / 18.7 | 21.8 / 27.4 | 22.6 / 25.7 | 21.1 / 25.2 | 19.1 / 22.0 | 20.5 / 22.1 | 21.2 / 28.6 | 11.6 |
| graphic | 365 | 8 | 17.3 / 22.2 | 23.4 / 37.8 | 25.1 / 29.8 | 22.0 / 30.6 | 18.5 / 27.7 | 20.6 / 23.0 | 22.2 / 34.9 | 12.0 |
| flChart | 365 | 8 | 15.6 / 18.7 | 22.7 / 26.9 | 19.3 / 22.1 | 21.3 / 29.8 | 19.9 / 26.3 | 25.8 / 27.8 | 21.1 / 28.5 | 12.3 |
| flChart | 365 | 12 | 16.3 / 29.1 | 35.6 / 41.0 | 34.6 / 37.0 | 44.6 / 47.8 | 55.6 / 62.2 | 48.4 / 59.4 | 42.5 / 59.9 | 12.7 |
| graphic | 365 | 12 | 20.9 / 34.1 | 41.8 / 52.1 | 43.4 / 49.7 | 52.2 / 62.3 | 60.9 / 66.2 | 59.7 / 64.3 | 51.6 / 67.5 | 12.8 |
| graphic | 3650 | 4 | 18.5 / 29.2 | 38.2 / 44.0 | 43.2 / 48.3 | 34.2 / 41.0 | 30.0 / 32.9 | 31.1 / 33.5 | 34.1 / 47.8 | 13.3 |
| flChart | 3650 | 4 | 14.7 / 18.8 | 37.9 / 40.0 | 19.9 / 28.1 | 31.3 / 34.8 | 29.6 / 34.3 | 26.7 / 28.8 | 29.0 / 42.9 | 13.4 |
| flChart | 3650 | 8 | 17.9 / 37.3 | 46.7 / 61.9 | 24.2 / 30.4 | 40.3 / 54.9 | 39.1 / 48.6 | 32.4 / 42.4 | 37.9 / 58.0 | 14.0 |
| graphic | 3650 | 8 | 26.6 / 35.0 | 48.2 / 60.9 | 60.8 / 66.5 | 49.1 / 57.3 | 36.1 / 40.9 | 36.4 / 38.8 | 47.1 / 61.9 | 14.1 |
| graphic | 3650 | 12 | 28.6 / 42.0 | 73.7 / 88.4 | 87.3 / 99.1 | 55.8 / 62.4 | 45.7 / 50.1 | 40.6 / 43.1 | 56.4 / 92.4 | 14.6 |
| flChart | 3650 | 12 | 19.9 / 24.3 | 65.9 / 72.4 | 45.9 / 53.9 | 45.7 / 48.2 | 44.8 / 52.4 | 72.5 / 83.4 | 45.0 / 84.6 | 14.7 |
| flChart | 50000 | 4 | 17.8 / 20.6 | 41.4 / 45.6 | 24.4 / 28.2 | 74.7 / 84.4 | 73.4 / 81.1 | 55.4 / 62.9 | 52.3 / 78.7 | 20.1 |
| graphic | 50000 | 4 | 21.9 / 32.4 | 43.9 / 58.0 | 51.0 / 54.9 | 80.9 / 85.4 | 71.7 / 75.0 | 74.9 / 77.5 | 71.4 / 83.5 | 20.1 |
| graphic | 50000 | 8 | 34.2 / 38.1 | 52.0 / 57.8 | 68.6 / 80.6 | 106.2 / 114.1 | 87.3 / 93.4 | 89.5 / 93.7 | 77.1 / 116.0 | 27.0 |
| flChart | 50000 | 8 | 26.0 / 29.7 | 51.3 / 57.0 | 30.3 / 37.6 | 97.1 / 126.0 | 91.5 / 95.9 | 67.3 / 80.1 | 64.6 / 100.8 | 27.1 |
| flChart | 50000 | 12 | 31.0 / 35.4 | 55.7 / 61.3 | 33.1 / 36.4 | 126.0 / 142.1 | 121.2 / 141.3 | 131.5 / 166.3 | 81.1 / 145.3 | 34.0 |
| graphic | 50000 | 12 | 48.9 / 64.0 | 69.0 / 76.9 | 93.3 / 102.9 | 144.7 / 159.5 | 122.6 / 131.9 | 115.9 / 124.5 | 115.9 / 154.6 | 34.0 |

## Interpretação e limites

- 18 combinações completas, 2.160 latências e 2.160 intervalos de frame no arquivo. A visualização de 365 pontos em quatro gráficos teve P95 de 19,8 ms com FL Chart e 18,7 ms com Graphic. A meta exploratória de 200 ms para montagem leve foi atendida nesse ambiente. A seleção por atualização programática do cursor ficou abaixo de 100 ms no P95 de todos os casos. Isso não mede latência de toque em hardware.
- FL Chart teve menor P95 de exibição em sete dos nove pares e menor P95 de zoom e RAF nos nove. Graphic teve vantagem no P95 de resize em seis. Não há superioridade universal. Com 12 gráficos e 50 mil pontos, o P95 de pan atingiu 142,1 ms e 159,5 ms, respectivamente. Ambos merecem otimização antes de uma integração densa. Não aplicar a meta Android de 16,7 ms às medições do Chromium.
- O heap JS após GC variou de 10,7 a 34,0 MiB ao crescer a massa. Cada motor compartilha o processo na mesma sequência. Uma conclusão sobre retenção exigiria ciclos prolongados sob carga fixa e observação nativa. O resultado não aprova o gate de ausência de crescimento contínuo.
- O navegador completou o teste sem solicitações externas bloqueadas. A POC não reproduz as fontes e telas do app. O cenário começa mascarado e só cria os gráficos se os dados estiverem visíveis. A ocultação desmonta gráficos, cursor e valor textual. Testes dos dois motores confirmam toque em outra série, teclado, zoom, deslocamento e ausência de valor semântico e renderer quando mascarado. Não há persistência, exportação ou snapshot na POC.
- `prepare.sh` com lockfile imutável, `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze --no-pub`, quatro testes da VM e build Web release passaram no projeto gerado. Uma repetição reportou aviso do shader do SDK stretch_effect.frag ao escrever em unit_test_assets e concluiu com 4/4 aprovados. A POC não avalia gestos nativos avançados, interoperabilidade de todos os tipos P0/P1/P2, leitor de tela real ou o desempenho das telas comerciais.

## Dependências e manutenção

Versões resolvidas em [pubspec.lock](../../../tool/chart_bench/pubspec.lock). A inspeção dos LICENSE dos pacotes locais confirma MIT para fl_chart 1.3.2 (Flutter 4 Fun) e graphic 2.7.0 (LIN Chen). Ambos devem conservar os avisos de copyright e a licença ao redistribuir. Graphic também fornece LICENSE_APPENDIX com referências a MIT, BSD, Apache e ISC. Validar a inclusão desses avisos no artefato antes de eventual adoção. No caminho dos motores, equatable 3.0.0, path_drawing 1.0.1 e path_parsing 1.1.0 usam termos MIT. collection 1.19.1, meta 1.19.0 e vector_math 2.4.3 usam termos BSD. Não houve auditoria jurídica ou aprovação de distribuição.

O changelog de FL Chart 1.3.2 registra adaptação ao Flutter 3.50. Graphic 2.7.0 mantém a API de variáveis, escalas e marcas declarativas. Trocar o motor exigiria revalidar a semântica, o desenho e as interações de cada visual atual. A medição de linhas não demonstrou ganho que justifique essa migração agora.

## Pendências de decisão

Revisar o artefato do workflow Android, que tem coleta independente. Confirmar em aparelho Android a navegação por TalkBack, alvos de toque e desempenho com GPU real. Revalidar retenção em regime estacionário, orçamento de tamanho por motor e avisos de licença. Submeter o ADR final ao mantenedor antes de adotar ou trocar uma biblioteca no app.
