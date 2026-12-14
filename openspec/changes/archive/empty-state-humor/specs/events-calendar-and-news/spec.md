# Calendário de eventos e notícias da carteira

Delta sobre `openspec/specs/events-calendar-and-news/spec.md`.

Os filtros e os segmentos não mudam. Este delta só fixa o texto do estado vazio. A frase de CORS do feed, quando o navegador bloqueia a origem, continua literal no requisito de atualização.

## ADDED Requirements

### Requirement: Textos de estado vazio da agenda

Quando a Agenda, Documentos ou Notícias não têm linha para mostrar, o app SHALL usar o texto e o botão da tabela de estado vazio em `design-system-and-branding`, no id correspondente. A frase de que a classe não tem documento CVM SHALL ser o id `classe-sem-protocolo`, para Renda Fixa, Previdência, Tesouro Direto e Cripto. O botão "Ver outras classes" SHALL limpar o filtro de classe. FII SHALL NOT usar esse id quando houver documento de FII para mostrar; na ausência de documento, FII SHALL usar `docs-cache` ou `docs-demo`, conforme a carteira. O botão "Atualizar documentos" e o botão "Buscar notícias" SHALL disparar a atualização já existente. A falha dessa atualização SHALL permanecer no status literal, fora do texto do vazio.

#### Scenario: Filtro da agenda

- **GIVEN** eventos na carteira e um filtro que não deixa nenhum
- **WHEN** a Agenda é desenhada
- **THEN** o título é "Nenhum evento com esse filtro."
- **THEN** a segunda linha diz que o recorte ficou exigente e que as datas dos proventos locais continuam quando o filtro deixa

#### Scenario: Documentos sem cache

- **GIVEN** uma carteira que não é demo e nenhum documento CVM em cache
- **WHEN** o segmento Documentos é desenhado
- **THEN** o título é "Nenhum documento CVM em cache."
- **THEN** a segunda linha é "A CVM ainda não passou por aqui. O topo espera sentado."
- **THEN** o botão "Atualizar documentos" está visível

#### Scenario: Classe sem protocolo

- **GIVEN** a carteira com Cripto
- **WHEN** o usuário filtra a agenda em Cripto
- **THEN** o título diz que Cripto não protocola documento CVM nesta agenda
- **THEN** a segunda linha é "O topo não insiste. Essa classe fica de fora da CVM."
- **THEN** o botão "Ver outras classes" limpa o filtro de classe

#### Scenario: Manchete que não é do ticker

- **GIVEN** o segmento Notícias com um texto de busca que não encontra manchete
- **WHEN** a lista é desenhada
- **THEN** o título é "Nenhuma manchete com esse filtro."
- **THEN** a segunda linha diz que a busca não completa com notícia genérica
