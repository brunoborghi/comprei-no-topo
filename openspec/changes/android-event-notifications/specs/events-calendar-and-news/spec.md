# Calendário de eventos e notícias da carteira

Delta sobre `openspec/specs/events-calendar-and-news/spec.md`.

O requisito "Atualização explícita, CORS e falha" continua valendo para a abertura da interface e para o botão. O trabalho abaixo é outro gesto: só existe com o aviso ligado, e não dispensa o botão.

## ADDED Requirements

### Requirement: Aviso local no Android, sem servidor de push

No Android, o app SHALL poder agendar um trabalho periódico que poste notificação local de data com, pagamento e documento CVM com a interface fechada. O app SHALL NOT usar FCM nem outro remetente remoto, e SHALL NOT enviar ticker, CNPJ ou snapshot a um servidor para decidir o aviso. A Web SHALL NOT pedir permissão de push do navegador e SHALL explicar que o aviso é do app Android. O trabalho SHALL NOT buscar RSS de notícia.

O trabalho SHALL rodar no máximo uma vez a cada 24 horas, sem alarme exato e sem serviço em primeiro plano. Data com e pagamento SHALL ser calculados do snapshot, sem rede, em `America/Sao_Paulo`. Documento SHALL ser buscado só quando o interruptor de documentos correspondente estiver ligado. Arquivo grande SHALL obedecer à regra de rede do requisito de documentos de FII, quando esse requisito existir; até lá, o ZIP do IPE SHALL ser pedido só em rede não medida.

#### Scenario: App fechado na data com

- **GIVEN** o aviso ligado, permissão concedida, uma posição ativa com data com hoje em São Paulo, e a interface fechada
- **WHEN** o trabalho periódico roda fora do horário silencioso
- **THEN** o Android mostra uma notificação local dessa data com

#### Scenario: Sem FCM

- **GIVEN** o aviso ligado
- **WHEN** o trabalho é agendado
- **THEN** o app não registra token de aparelho e não envia a lista de tickers a um servidor

#### Scenario: Web

- **GIVEN** a build Web
- **WHEN** Config está visível
- **THEN** a seção de avisos informa que o recurso é do app Android e não pede permissão ao navegador

### Requirement: Permissão e interruptores

O interruptor-mestre SHALL nascer desligado. A primeira abertura do app SHALL NOT pedir `POST_NOTIFICATIONS`. Ao ligar o mestre no Android 13 ou mais novo, o app SHALL explicar o motivo e só então pedir a permissão. Se o usuário negar, o mestre SHALL permanecer desligado e o app SHALL mostrar uma frase literal, sem pedir de novo naquele gesto. Se a permissão for revogada depois, ao voltar ao primeiro plano o app SHALL desligar o mestre e SHALL cancelar o trabalho.

Com o mestre ligado pela primeira vez, os interruptores de data com, pagamento e fatos relevantes SHALL nascer ligados, e o de outros documentos SHALL nascer desligado. As preferências SHALL ficar nas configurações locais e SHALL NOT entrar em `Snapshot.toJson()`. Enquanto `source.kind` é `demo`, o título de cada notificação SHALL começar com "Demonstração". Config SHALL dizer que a carteira demo avisa com esse prefixo. As regras de "só hoje", de deduplicação e de não despejar o histórico SHALL valer também para a demo.

O horário silencioso padrão SHALL ser 21:00–07:00 em `America/Sao_Paulo`. Notificação que cair nessa janela SHALL esperar 07:00. Data com e pagamento SHALL continuar esperando a primeira janela depois das 08:00, que já é depois do fim do silêncio. O app SHALL NOT postar uma notificação por hora de atraso.

#### Scenario: Permissão negada

- **GIVEN** o Android 13 ou mais novo e o mestre desligado
- **WHEN** o usuário liga o mestre e nega a permissão do sistema
- **THEN** o mestre fica desligado, nenhum trabalho fica agendado, e o texto é literal

#### Scenario: Demo

- **GIVEN** a carteira demo, o mestre ligado, permissão concedida, e uma data com hoje em São Paulo
- **WHEN** o trabalho roda depois das 08:00
- **THEN** a notificação é postada e o título começa com "Demonstração"

### Requirement: Canais, texto e deduplicação

O app SHALL criar três canais: `carteira_datas` (importância default) para data com e pagamento, `cvm_fatos` (importância high) para cada `fato_relevante`, e `cvm_documentos` (importância default) para um resumo dos demais documentos novos do dia. O resumo SHALL ser postado só com o interruptor de outros documentos ligado.

O título e o corpo SHALL NOT conter valor em reais, quantidade, preço nem percentual da carteira. A visibilidade SHALL ser privada: na tela bloqueada o texto público SHALL ser "Evento da carteira", sem ticker. O toque numa data com ou num pagamento SHALL abrir a Agenda. O toque num fato relevante ou no resumo SHALL abrir Documentos.

Data com e pagamento SHALL ser avisados só quando `occursOn` é o dia corrente em `America/Sao_Paulo`. No máximo três data com e três pagamentos SHALL virar aviso individual nesse dia, na ordem alfabética do ticker. Do quarto em diante, o restante daquele tipo SHALL virar um único aviso cujo título contém "mais N" e "hoje", em que N é a quantidade que ficou de fora dos três. Na demo, esse resumo também SHALL começar com "Demonstração". O toque nesse resumo SHALL abrir a Agenda. Documento SHALL ser avisado só se a data de entrega ou de recebimento está nos últimos 3 dias. A primeira execução com o aviso ligado SHALL marcar o histórico anterior como já visto e SHALL NOT despejar o ano inteiro. A mesma chave (ticker, tipo, data e URL ou título) SHALL NOT gerar um segundo aviso. Importar um snapshot ou restaurar a demo SHALL apagar essas chaves e SHALL NOT apagar os interruptores.

#### Scenario: Sem valor na notificação

- **GIVEN** um provento local cujo título de agenda inclui o valor líquido
- **WHEN** a notificação de pagamento é composta
- **THEN** o texto não contém "R$" nem o valor

#### Scenario: Fato relevante uma vez

- **GIVEN** um fato relevante já avisado
- **WHEN** o trabalho roda de novo
- **THEN** esse fato não gera outra notificação

#### Scenario: Dezesseis pagamentos no mesmo dia

- **GIVEN** a carteira demo com 16 pagamentos cuja data é hoje em São Paulo, e o aviso de pagamento ligado
- **WHEN** o trabalho posta os avisos depois das 08:00
- **THEN** existem três notificações individuais de pagamento, com prefixo "Demonstração"
- **THEN** existe uma quarta notificação cujo título contém "Demonstração", "mais 13" e "hoje"
- **THEN** não existem 16 notificações de pagamento

#### Scenario: Outros documentos em resumo

- **GIVEN** três relatórios novos na janela de 3 dias e o interruptor de outros documentos ligado
- **WHEN** o trabalho posta avisos
- **THEN** existe uma notificação de resumo, e não três notificações de relatório

#### Scenario: Importação limpa o já avisado

- **GIVEN** chaves de aviso gravadas
- **WHEN** o usuário importa um snapshot
- **THEN** as chaves são apagadas e os interruptores permanecem como estavam
