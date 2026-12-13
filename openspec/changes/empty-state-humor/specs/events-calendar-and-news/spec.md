# Calendário de eventos e notícias da carteira

Delta sobre `openspec/specs/events-calendar-and-news/spec.md`.

Os filtros e os segmentos não mudam. Este delta só fixa o texto do estado vazio. A frase de CORS do feed, quando o navegador bloqueia a origem, continua literal no requisito de atualização.

## ADDED Requirements

### Requirement: Textos de estado vazio da agenda

Quando a Agenda, Documentos ou Notícias não têm linha para mostrar, o app SHALL usar o texto da tabela de estado vazio em `design-system-and-branding`, no id correspondente. O app SHALL NOT substituir a segunda linha literal de `docs-cache`, `noticias-vazia` ou `classe-sem-protocolo` por humor. A frase de que a classe não tem documento CVM SHALL ser o id `classe-sem-protocolo`, para Renda Fixa, Previdência, Tesouro Direto e Cripto. FII SHALL NOT usar esse id quando houver documento de FII para mostrar; na ausência de documento, FII SHALL usar `docs-cache` ou `docs-demo`, conforme a carteira.

#### Scenario: Filtro da agenda

- **GIVEN** eventos na carteira e um filtro que não deixa nenhum
- **WHEN** a Agenda é desenhada
- **THEN** o título é "Nenhum evento com esse filtro."
- **THEN** a segunda linha diz que o recorte ficou exigente e que as datas dos proventos locais continuam quando o filtro deixa

#### Scenario: Documentos sem cache

- **GIVEN** uma carteira que não é demo e nenhum documento CVM em cache
- **WHEN** o segmento Documentos é desenhado
- **THEN** o título é "Nenhum documento CVM em cache."
- **THEN** a segunda linha pede atualizar no Android e explica que, na Web, sem o endereço do Worker, o navegador não alcança a CVM
- **THEN** a segunda linha não faz piada

#### Scenario: Classe sem protocolo

- **GIVEN** a carteira com Cripto
- **WHEN** o usuário filtra a agenda em Cripto
- **THEN** o título diz que Cripto não protocola documento CVM nesta agenda
- **THEN** a segunda linha contém "Não é falha de rede."

#### Scenario: Manchete que não é do ticker

- **GIVEN** o segmento Notícias com um texto de busca que não encontra manchete
- **WHEN** a lista é desenhada
- **THEN** o título é "Nenhuma manchete com esse filtro."
- **THEN** a segunda linha diz que a busca não completa com notícia genérica
