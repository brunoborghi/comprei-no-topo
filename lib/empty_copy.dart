/// Textos fechados dos estados vazios. Título factual, humor só na segunda linha.
class EmptyCopy {
  final String title;
  final String subtitle;
  final String? action;
  const EmptyCopy(this.title, this.subtitle, [this.action]);
}

const emptyCarteiraBusca = EmptyCopy(
  'Nenhum ativo encontrado.',
  'Nem no topo. Tente outro ticker ou outro nome.',
);

const emptyCarteiraVazia = EmptyCopy(
  'Nenhum ativo na carteira.',
  'O topo está livre. Quando entrar uma posição, ela aparece aqui.',
);

const emptyLancamentosFiltro = EmptyCopy(
  'Nenhum lançamento com esse filtro.',
  'O topo também passa um pregão sem ordem.',
);

const emptyLancamentosVazio = EmptyCopy(
  'Nenhum lançamento.',
  'A primeira ordem ainda não foi lançada. O botão de novo lançamento continua aí.',
);

const emptyFolhaLancamentos = EmptyCopy(
  'Nenhum lançamento neste ativo.',
  'Entrou na carteira sem deixar rastro. O próximo fica registrado aqui.',
);

const emptyProventosFiltro = EmptyCopy(
  'Nenhum provento com esse filtro.',
  'O caixa ainda não avisou. Vale outro status ou outro ticker.',
);

const emptyProventosVazio = EmptyCopy(
  'Nenhum provento por aqui.',
  'Quando houver pagamento, a linha aparece. Até lá, o gráfico espera.',
);

const emptyAporte = EmptyCopy(
  'Nenhum ativo abaixo do % ideal.',
  'Até quem compra no topo acerta o peso às vezes.',
);

const emptyResumoEventos = EmptyCopy(
  'Nenhum evento futuro na carteira.',
  'A agenda está mais quieta que o grupo. Ver agenda continua aí.',
);

const emptyAgendaFiltro = EmptyCopy(
  'Nenhum evento com esse filtro.',
  'O recorte ficou exigente. As datas dos proventos locais continuam na agenda quando o filtro deixa.',
);

const emptyDocsDemo = EmptyCopy(
  'Nenhum documento de demonstração com esse filtro.',
  'Até a demo tem limite. Os exemplos usam só os tickers fictícios desta carteira.',
);

const emptyDocsCache = EmptyCopy(
  'Nenhum documento CVM em cache.',
  'A CVM ainda não passou por aqui. O topo espera sentado.',
  'Atualizar documentos',
);

const emptyNoticiasFiltro = EmptyCopy(
  'Nenhuma manchete com esse filtro.',
  'O mercado falou de outra coisa. A busca não completa com notícia genérica.',
);

const emptyNoticiasDemo = EmptyCopy(
  'Nenhuma notícia de demonstração com esse filtro.',
  'Os exemplos são fictícios e só citam ticker da carteira demo.',
);

const emptyNoticiasVazia = EmptyCopy(
  'Nenhuma notícia da carteira ativa.',
  'Silêncio no feed. Até o topo ficou sem assunto.',
  'Buscar notícias',
);

const emptyClasseSubtitle =
    'O topo não insiste. Essa classe fica de fora da CVM.';

const emptyClasseAction = 'Ver outras classes';

const emptySerieGrafico = EmptyCopy(
  'Nenhuma série no gráfico.',
  'O topo ficou sem régua.',
  'Mostrar todas as séries',
);

String emptyClasseTitle(String label) =>
    '$label não protocola documento CVM nesta agenda.';
