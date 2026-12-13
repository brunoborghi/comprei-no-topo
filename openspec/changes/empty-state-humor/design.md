# Desenho

Onde a voz do nome entra, e onde ela atrapalha. O componente já existe: `CntEmptyState` em `lib/design_system/cnt_empty_state.dart`. O comentário do código diz "Título factual. A segunda linha, se existir, é seca. Sem piada." A spec de design system repete isso. Este change troca essa regra e trava o texto, para a implementação não improvisar.

## O que é vazio e o que é erro

Vazio é lista, filtro ou card sem linha, com a tela no lugar. A pessoa não quebrou nada. Cabe uma segunda linha no espírito de quem comprou no topo: leve, curta, autodepreciativa, sem humilhar.

Erro é falha de parse, rede bloqueada, importação recusada, formulário incompleto, exclusão ou restauração. A pessoa precisa da frase verdadeira para decidir o próximo passo. Humor ali esconde o problema. Esses textos não ganham segunda linha engraçada e não trocam a frase que já está no ar.

O título do vazio continua nomeando a ausência ("Nenhum lançamento com esse filtro."). A piada mora na segunda linha. Título opaco ("Eita.") não entra: Bruno aprovou a tabela com o título factual e o humor na segunda linha.

Documento sem cache, notícia ainda não buscada, classe sem protocolo e gráfico sem série também levam humor. A instrução que estava nessa frase foi para um botão. Se o botão de atualizar falhar, o status de CORS continua literal, fora do vazio.

## Textos

Título numa linha. Segunda linha numa linha, podendo quebrar na tela estreita. Sem emoji. Sem ponto de exclamação. Sem citar prejuízo, "perda", meta estourada ou valor em reais.

| Id | Onde está hoje | Título | Segunda linha |
| --- | --- | --- | --- |
| `carteira-busca` | `lib/pages/carteira.dart`, busca ou filtro sem ativo | Nenhum ativo encontrado. | Nem no topo. Tente outro ticker ou outro nome. |
| `carteira-vazia` | o mesmo widget, se não houver posição aberta e não houver filtro | Nenhum ativo na carteira. | O topo está livre. Quando entrar uma posição, ela aparece aqui. |
| `lancamentos-filtro` | `lib/pages/lancamentos.dart`, com texto, classe ou tipo aplicado e lista vazia | Nenhum lançamento com esse filtro. | O topo também passa um pregão sem ordem. |
| `lancamentos-vazio` | a mesma lista, sem filtro e sem lançamento | Nenhum lançamento. | A primeira ordem ainda não foi lançada. O botão de novo lançamento continua aí. |
| `folha-lancamentos` | `lib/widgets.dart`, histórico do ativo vazio | Nenhum lançamento neste ativo. | Entrou na carteira sem deixar rastro. O próximo fica registrado aqui. |
| `proventos-filtro` | `lib/pages/proventos.dart`, busca ou status sem linha | Nenhum provento com esse filtro. | O caixa ainda não avisou. Vale outro status ou outro ticker. |
| `proventos-vazio` | a mesma lista, sem filtro e sem provento | Nenhum provento por aqui. | Quando houver pagamento, a linha aparece. Até lá, o gráfico espera. |
| `aporte` | `lib/pages/resumo.dart`, nenhum ativo abaixo do % ideal | Nenhum ativo abaixo do % ideal. | Até quem compra no topo acerta o peso às vezes. |
| `resumo-eventos` | card "Próximos eventos" sem linha futura | Nenhum evento futuro na carteira. | A agenda está mais quieta que o grupo. Ver agenda continua aí. |
| `agenda-filtro` | `lib/pages/eventos.dart`, Agenda sem linha no recorte | Nenhum evento com esse filtro. | O recorte ficou exigente. As datas dos proventos locais continuam na agenda quando o filtro deixa. |
| `docs-demo` | Documentos, carteira demo, filtro sem linha | Nenhum documento de demonstração com esse filtro. | Até a demo tem limite. Os exemplos usam só os tickers fictícios desta carteira. |
| `docs-cache` | Documentos, carteira que não é demo, cache sem linha | Nenhum documento CVM em cache. | A CVM ainda não passou por aqui. O topo espera sentado. Botão: Atualizar documentos. |
| `noticias-filtro` | Notícias, texto ou categoria sem manchete | Nenhuma manchete com esse filtro. | O mercado falou de outra coisa. A busca não completa com notícia genérica. |
| `noticias-demo` | Notícias, demo, sem manchete de exemplo no recorte | Nenhuma notícia de demonstração com esse filtro. | Os exemplos são fictícios e só citam ticker da carteira demo. |
| `noticias-vazia` | Notícias, carteira que não é demo, cache sem manchete | Nenhuma notícia da carteira ativa. | Silêncio no feed. Até o topo ficou sem assunto. Botão: Buscar notícias. |
| `classe-sem-protocolo` | Renda Fixa, Previdência, Tesouro ou Cripto filtrados na agenda | {Classe} não protocola documento CVM nesta agenda. | O topo não insiste. Essa classe fica de fora da CVM. Botão: Ver outras classes. |
| `serie-grafico` | Rentabilidade, todas as séries desligadas | Nenhuma série no gráfico. | O topo ficou sem régua. Botão: Mostrar todas as séries. |

`{Classe}` é o rótulo que `classMeta` já mostra ("Renda Fixa", "Previdência", "Tesouro Direto", "Cripto"). FII deixa essa frase quando o change `fii-documents` entrar. Até lá, se alguém filtrar FII sem documento, cai no vazio de documento, não nesta frase: FII não está no conjunto "sem protocolo" só por causa do humor. Quem mexe na lista de classes é o change de FII. Este change só escreve a frase das classes que continuarem sem protocolo.

Bruno pediu humor também nesses vazios, e a instrução foi para o botão. "Atualizar documentos" e "Buscar notícias" disparam a atualização que já existe. Se ela falhar, o status literal de CORS aparece fora do vazio. "Ver outras classes" limpa o filtro. "Mostrar todas as séries" religa o gráfico.

## O que permanece literal

Estas frases ficam como estão. A implementação não as "melhora".

| Situação | Frase que permanece |
| --- | --- |
| Cotação bloqueada na Web | Navegador bloqueou o Yahoo Finance (CORS) — no app Android funciona |
| Feed bloqueado na Web, sem Worker | Navegador bloqueou a CVM e o RSS (CORS) — no app Android funciona. A agenda local continua. |
| Blob local ilegível | Dados locais inválidos, snapshot inicial recarregado (…) |
| Falha ao gravar | Falha ao salvar localmente: … |
| Importação recusada | Falha ao importar: … e, quando falta `positions`, JSON sem a lista "positions" — não parece um snapshot do Comprei no Topo. |
| Exportação cancelada | Exportação cancelada |
| Arquivo não salvo | Não deu para salvar o arquivo; JSON copiado para a área de transferência. |
| Restaurar a demo | Título "Restaurar snapshot inicial?" e o parágrafo que avisa que lançamentos manuais e importações serão perdidos |
| Formulário de lançamento | Informe o ticker. / Informe o valor. / Informe a quantidade. / Informe o preço unitário. |
| Lote de notícia parcial | A frase que diz quantos tickers ficaram de fora e que a lista anterior foi mantida |
| Status de cotação com falha parcial | A frase que conta quantos ficaram sem cotação |

Não há, hoje, um botão de apagar lançamento linha a linha. A exclusão que existe é restaurar a demo. Se um controle de apagar entrar depois, o diálogo dele nasce literal, na mesma regra.

O aporte vazio não é "meta perdida". É o contrário: nada está abaixo do ideal. A segunda linha pode brincar com o nome. Ela não fala em fracasso de meta de patrimônio nem de provento.

## Testes que a implementação ajusta

`test/eventos_page_test.dart` procura "Nenhum evento futuro na carteira" e "Nenhum evento com esse filtro.". Esses títulos permanecem. O teste passa a procurar também a segunda linha nova. O teste de Renda Fixa passa a procurar "O topo não insiste." e o botão "Ver outras classes".

## Convívio com os changes irmãos

- `web-live-proxy` e `fii-documents` podem precisar de uma frase de status quando o Worker falha. Essa frase é erro, literal, e não usa a tabela acima.
- O botão de atualizar é o gesto. A frase de CORS, quando o Worker não está configurado ou o navegador bloqueia, continua no status, literal.
- Notificação não é estado vazio. O texto dela está no change `android-event-notifications`.

## Decisões do Bruno

Registradas em 13/12/2026. A tabela da spec é o texto da implementação.

1. **Tabela.** Entra como estava, nos ids que já eram humor. Título nomeia o vazio. A segunda linha leva o humor, inclusive a palavra "topo". Sem prejuízo, perda, meta estourada ou valor em reais.
2. **Filtro e lista vazia.** Frases distintas em Carteira, Lançamentos e Proventos.
3. **Vazio que explicava uma falha.** Também ganha humor. A instrução foi para o botão: "Atualizar documentos", "Buscar notícias", "Ver outras classes" e "Mostrar todas as séries". A frase de CORS continua no status, literal, quando o botão falha.
4. **"Topo".** Pode aparecer na segunda linha, no tom da tabela.
