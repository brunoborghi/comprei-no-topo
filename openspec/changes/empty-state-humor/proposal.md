# Humor leve nos estados vazios

Discovery only. Este change não altera `lib/`, `web/`, `android/`, `pubspec.yaml` nem workflows. A implementação começa depois de um sim do maintainer, como manda `openspec/AGENTS.md`.

O design system que já está no ar pede título factual e proíbe piada no estado vazio. Bruno pediu humor leve, no espírito do nome Comprei no Topo. Erro, exclusão, falha de importação e cotação bloqueada continuam literais.

## Problema

A lista vazia hoje repete "Nenhum lançamento." e "Nada encontrado com esse filtro." em tom de manual. O nome do app é uma piada de investidor. A tela vazia é o lugar em que essa voz cabe. A tela de erro não é.

## Resultado para o usuário

Onde a lista, o filtro ou o card não têm linha, o título continua dizendo o que está vazio, e a segunda linha é humor autodepreciativo, curto, sem zombar de prejuízo, de meta perdida ou de dado que faltou por falha. Onde a segunda linha é o único aviso de como obter o dado, ou de que não é erro de rede, ela permanece literal. Cotação bloqueada, importação, restauração da demo e validação de formulário não mudam de frase.

## Objetivos

- Trocar a regra do `CntEmptyState`: a segunda linha dos vazios de lista pode ter humor leve.
- Fixar o texto de cada vazio que o app já desenha, para a implementação não inventar piada na hora.
- Separar "filtro não achou" de "a lista inteira está vazia", onde hoje a mesma frase fala em filtro mesmo sem filtro.
- Manter literais: CORS de cotação, CORS do feed, falha de importação, diálogo de restaurar a demo, erro de formulário, status de parse e a frase "Selecione ao menos uma série".

## Fora de escopo

- Reescrever rótulo de botão, KPI, hero, diálogo de meta ou snack de sucesso.
- Piada em prejuízo, perda, meta não atingida, exclusão, arquivo inválido ou cotação que falhou.
- Mudar ícone, raio ou cor do `CntEmptyState`.
- Inventar estado vazio em tela que hoje não tem.
- Notificação, Worker e documento de FII. Os changes irmãos cuidam disso. Se a segunda linha deles for instrução, ela fica literal e este change não a cobre de piada.

## Limites de escopo

- Copy em pt-BR. Sem dado financeiro real. Os exemplos de ticker na spec são os que a interface já usa como dica de busca, não uma posição nova.
- Um codebase. O mesmo texto na Web e no Android.

## Capacidades

- `design-system-and-branding` — a regra do empty state e a tabela de textos. Delta em `specs/design-system-and-branding/spec.md`.
- `portfolio-overview` — o card "Próximos eventos" sem evento futuro usa o texto da tabela. Delta em `specs/portfolio-overview/spec.md`.
- `events-calendar-and-news` — os vazios da Agenda, de Documentos, de Notícias e da classe sem protocolo. Delta em `specs/events-calendar-and-news/spec.md`.

## Critérios de sucesso

- Cada vazio listado na spec mostra o título e a segunda linha combinados, no tema claro e no escuro.
- Busca da Carteira sem resultado não usa a mesma frase de uma carteira sem posição nenhuma.
- Importar um JSON sem `positions` continua com a frase de que o arquivo não é um snapshot. Sem piada.
- Atualizar cotações na Web bloqueada continua com "Navegador bloqueou o Yahoo Finance (CORS) — no app Android funciona".
- O diálogo de restaurar a demo continua descrevendo a perda dos lançamentos, sem trocadilho.
- "Selecione ao menos uma série" permanece essa frase.
