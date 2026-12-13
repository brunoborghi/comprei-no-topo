# Desenho

Onde a voz do nome entra, e onde ela atrapalha. O componente já existe: `CntEmptyState` em `lib/design_system/cnt_empty_state.dart`. O comentário do código diz "Título factual. A segunda linha, se existir, é seca. Sem piada." A spec de design system repete isso. Este change troca essa regra e trava o texto, para a implementação não improvisar.

## O que é vazio e o que é erro

Vazio é lista, filtro ou card sem linha, com a tela no lugar. A pessoa não quebrou nada. Cabe uma segunda linha no espírito de quem comprou no topo: leve, curta, autodepreciativa, sem humilhar.

Erro é falha de parse, rede bloqueada, importação recusada, formulário incompleto, exclusão ou restauração. A pessoa precisa da frase verdadeira para decidir o próximo passo. Humor ali esconde o problema. Esses textos não ganham segunda linha engraçada e não trocam a frase que já está no ar.

O título do vazio continua nomeando a ausência ("Nenhum lançamento com esse filtro."). A piada mora na segunda linha. Título opaco ("Eita.") obriga a pessoa a decifrar a tela. A pergunta em aberto no fim deste arquivo oferece inverter isso, se o Bruno quiser a piada no título.

Onde a segunda linha é a única explicação operacional, ela fica literal. Isso vale para documento sem cache, notícia que ainda não foi buscada, e a classe que não protocola na CVM ("não é falha de rede"). Uma piada no lugar dessa frase faz a pessoa achar que o app quebrou.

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
| `docs-cache` | Documentos, carteira que não é demo, cache sem linha | Nenhum documento CVM em cache. | No Android, atualize para buscar os documentos. Na Web, sem o endereço do Worker, o navegador não alcança a CVM. |
| `noticias-filtro` | Notícias, texto ou categoria sem manchete | Nenhuma manchete com esse filtro. | O mercado falou de outra coisa. A busca não completa com notícia genérica. |
| `noticias-demo` | Notícias, demo, sem manchete de exemplo no recorte | Nenhuma notícia de demonstração com esse filtro. | Os exemplos são fictícios e só citam ticker da carteira demo. |
| `noticias-vazia` | Notícias, carteira que não é demo, cache sem manchete | Nenhuma notícia da carteira ativa. | Atualize para buscar as manchetes dos tickers ativos. Na Web, sem o endereço do Worker, o navegador não alcança o feed. |
| `classe-sem-protocolo` | Renda Fixa, Previdência, Tesouro ou Cripto filtrados na agenda | {Classe} não protocola documento CVM nesta agenda. | Não é falha de rede. Datas de provento, quando existem, aparecem nas outras classes. |

`{Classe}` é o rótulo que `classMeta` já mostra ("Renda Fixa", "Previdência", "Tesouro Direto", "Cripto"). FII deixa essa frase quando o change `fii-documents` entrar. Até lá, se alguém filtrar FII sem documento, cai no vazio de documento, não nesta frase: FII não está no conjunto "sem protocolo" só por causa do humor. Quem mexe na lista de classes é o change de FII. Este change só escreve a frase das classes que continuarem sem protocolo.

`docs-cache`, `noticias-vazia` e `classe-sem-protocolo` têm segunda linha literal de propósito. A piada não substitui "atualize", "Worker" nem "não é falha de rede".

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
| Série do gráfico de rentabilidade toda desligada | Selecione ao menos uma série |
| Lote de notícia parcial | A frase que diz quantos tickers ficaram de fora e que a lista anterior foi mantida |
| Status de cotação com falha parcial | A frase que conta quantos ficaram sem cotação |

Não há, hoje, um botão de apagar lançamento linha a linha. A exclusão que existe é restaurar a demo. Se um controle de apagar entrar depois, o diálogo dele nasce literal, na mesma regra.

O aporte vazio não é "meta perdida". É o contrário: nada está abaixo do ideal. A segunda linha pode brincar com o nome. Ela não fala em fracasso de meta de patrimônio nem de provento.

## Testes que a implementação ajusta

`test/eventos_page_test.dart` procura "Nenhum evento futuro na carteira" e "Nenhum evento com esse filtro.". Esses títulos permanecem. O teste passa a procurar também a segunda linha nova. O teste de Renda Fixa passa a procurar "não protocola documento CVM nesta agenda" e "Não é falha de rede".

## Convívio com os changes irmãos

- `web-live-proxy` e `fii-documents` podem precisar de uma frase de status quando o Worker falha. Essa frase é erro, literal, e não usa a tabela acima.
- A segunda linha de `docs-cache` e de `noticias-vazia` já cita o Worker, para não ficar mentirosa no dia em que a URL existir. Sem a URL, a frase continua verdadeira: o navegador não alcança a CVM.
- Notificação não é estado vazio. O texto dela está no change `android-event-notifications`.

## Perguntas abertas para o Bruno

### 1. A tabela acima entra como está?

É o texto que a implementação cola. Mudar uma linha aqui evita reescrever a tela depois.

- **A — Recomendado.** Aprovar a tabela. Título nomeia o vazio. A segunda linha leva o humor, exceto onde a tabela já marca instrução literal.
- **B.** Humor no título ("O topo não achou esse ticker.") e segunda linha seca, só o próximo passo.
- **C.** Aprovar a tabela, mas trocar qualquer linha que você reescrever na resposta. O resto fica.
- **D.** Voltar ao tom factual do design system que já está no ar. Aí este change não se implementa.

**Recomendação:** A. O título factual mantém a tela escaneável, e a segunda linha é o lugar em que o nome do app aparece sem atrapalhar quem só quer saber se o filtro zerou. D ignora o sim que você já deu para o humor leve.

### 2. Filtro vazio e lista vazia usam a mesma frase?

Hoje Lançamentos e Proventos dizem "Nada encontrado com esse filtro." mesmo quando não há filtro nenhum. A tabela separa os dois casos.

- **A — Recomendado.** Duas frases, como na tabela (`lancamentos-filtro` / `lancamentos-vazio`, e o par de Proventos, e o par da Carteira).
- **B.** Uma frase só por tela, a do filtro, também quando a lista inteira está vazia.
- **C.** Uma frase só por tela, a da lista vazia, também quando o que zerou foi o filtro.

**Recomendação:** A. "Com esse filtro" quando ninguém filtrou é informação errada, e não é humor. C esconde que foi o recorte, não a carteira, que zerou a lista.

### 3. Até onde o humor vai nos vazios que também explicam uma falha?

Documento sem cache, feed sem busca, classe sem protocolo e o gráfico sem série misturam "não há linha" com "não é um bug" ou "faça isto".

- **A — Recomendado.** Como na tabela: `docs-cache`, `noticias-vazia` e `classe-sem-protocolo` com segunda linha literal. "Selecione ao menos uma série" permanece essa frase, sem segunda linha. O humor fica nos outros ids.
- **B.** Segunda linha de humor também nesses quatro, e a instrução vai para um botão ou para o status, fora do empty state.
- **C.** Esses quatro permanecem 100% como o texto de hoje, sem nem trocar "não tem protocolo CVM nesta agenda" por "não protocola documento CVM nesta agenda".

**Recomendação:** A. A pessoa que vê "não é falha de rede" precisa ler isso, não uma piada no lugar. B fica mais engraçado e espalha a instrução. C também é seguro; A só afia o título da classe, e a segunda linha segue sendo a explicação.

### 4. A segunda linha pode citar "topo"?

O nome do app é a piada. Algumas linhas da tabela usam "topo" e "quem compra no topo". Nenhuma cita prejuízo.

- **A — Recomendado.** Pode, no tom da tabela. Sem "prejuízo", sem "perda", sem meta estourada, sem valor em reais.
- **B.** Sem citar o nome nem a palavra "topo". Humor genérico de lista vazia.
- **C.** A palavra "topo" só na linha do aporte, que é o caso em que a carteira está no peso, não faltando dado.

**Recomendação:** A. É o espírito que você descreveu. A trava contra zombar de prejuízo fica na spec mesmo com A. C é o meio-termo se "topo" em toda lista vazia cansar.
