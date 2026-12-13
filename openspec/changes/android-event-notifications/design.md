# Desenho

Como o Android avisa data com, pagamento e documento CVM com o processo de UI morto, sem transformar o Worker num servidor de push.

## Por que notificação local, e não FCM

Os dois caminhos acordam o aparelho de jeitos diferentes.

| | WorkManager + notificação local | FCM |
| --- | --- | --- |
| Quem decide que o evento é da carteira | O aparelho, lendo o snapshot que já está no disco | Um remetente. Para filtrar a carteira, esse remetente precisa dos tickers |
| App fechado | O sistema dispara o trabalho. Pode atrasar no Doze e em fabricante que mata segundo plano. Force-stop segura até a próxima abertura | O Google entrega o push e o app acorda com mais folga |
| Conta e servidor | Nenhum. Sem token de aparelho | Projeto Firebase, token do aparelho, e alguém para enviar. O Worker do change `web-live-proxy` teria de guardar esse token |
| Data com | Sai do snapshot, offline | Também precisaria de uma cópia das datas fora do aparelho |
| Privacidade | Quantidade e preço não saem do aparelho | O remetente passa a conhecer a composição da carteira |

O produto não tem backend e não sobe a carteira. FCM empurra a lista de tickers para um servidor, que é o contrário do que o calendário já promete. A recomendação é WorkManager (`workmanager`) e notificação local (`flutter_local_notifications`), no PR de código. Pacote novo não entra neste discovery.

O custo está dito na tela, em frase literal: o Android pode atrasar o trabalho, e um force-stop segura o aviso até o app ser aberto de novo. Não há alarme exato. Não há serviço em primeiro plano.

## O que roda com o app fechado

Um trabalho periódico único, nome estável `cnt-event-check`, a cada 24 horas, com folga de algumas horas (o WorkManager não promete o minuto). Sem `expedited`. Sem rede obrigatória no constraint do trabalho inteiro: a parte de data com roda offline; a parte de documento só baixa se a rede servir.

O callback não abre a UI. Ele lê o mesmo arquivo de estado que `lib/storage.dart` já grava e o cache do feed.

1. Se `source.kind` é `demo`, ou o interruptor-mestre está desligado, ou a permissão foi revogada: não posta nada. Se o mestre está desligado, o trabalho nem fica agendado.
2. Calcula data com e pagamento do snapshot, como a agenda já faz, no fuso `America/Sao_Paulo`.
3. Se o interruptor de documentos está ligado, e a rede é não medida (Wi-Fi), atualiza o lote de documentos com as mesmas regras do botão: IPE do ano, e o arquivo de FII só como o change `fii-documents` permitir (extrato pequeno ou CSV condicional; nunca os 39 MB em rede móvel). Se a URL do Worker existir, o JSON pequeno pode vir por ela em qualquer rede. O RSS de notícia não entra neste passo.
4. Compara com o conjunto do que já foi avisado. Posta o que for novo e grava a chave.

Chave: ticker, `eventType`, `occursOn`, `documentUrl` ou título se a URL vier vazia. O conjunto mora em `comprei_no_topo_notices.json` (Android) e, se um dia a Web ganhar preferência, a chave irmã de preferences. Fora do snapshot. Importar ou restaurar a demo apaga o conjunto. Os interruptores ficam.

Abrir a interface continua sem buscar. O botão de atualizar continua existindo. Documento que o usuário já trouxe pelo botão entra no conjunto de "já visto" e não gera aviso em seguida pelo mesmo item.

Datas perdidas: data com e pagamento só avisam se `occursOn` é hoje em São Paulo. Se o trabalho atrasar para o dia seguinte, aquele dia não é recuperado. Documento avisa se a data de entrega ou de recebimento está nos últimos 3 dias e a chave ainda não foi gravada. Isso evita despejar o ano inteiro na primeira vez que o aviso é ligado: a primeira execução marca o histórico como visto e só avisa o que cai nessa janela. A frase em Config diz isso, literal.

## Permissão

`POST_NOTIFICATIONS` é runtime no Android 13 (API 33)+. Abaixo disso o sistema não pede essa permissão; o interruptor basta.

Fluxo ao ligar o mestre:

1. Diálogo do app, antes do diálogo do sistema, em pt-BR: o app avisa data com, pagamento e documento novo da CVM com o app fechado. Sem valor da carteira. Botões "Agora não" e "Continuar".
2. "Continuar" chama o pedido do sistema.
3. Concedido: o mestre fica ligado, os canais são criados, o trabalho é agendado.
4. Negado: o mestre volta a desligado. Subtítulo literal de como autorizar nas configurações do sistema. O app não pede de novo no mesmo gesto. Se o sistema não for mais mostrar o diálogo, o subtítulo leva às configurações do app.
5. Ao voltar para o primeiro plano, se a permissão sumiu, o mestre desliga e o trabalho é cancelado. Frase literal.

A primeira abertura do app, o Resumo e a tela Eventos não pedem permissão.

## Canais e interruptores

Canais do Android, para o sistema controlar som à parte:

| Id | Nome visível | Importância | O que posta |
| --- | --- | --- | --- |
| `carteira_datas` | Datas da carteira | default | Data com e pagamento |
| `cvm_fatos` | Fatos relevantes | high | `fato_relevante` |
| `cvm_documentos` | Documentos da carteira | default | O resumo dos outros documentos |

Config, no Android, seção "Avisos":

- Mestre "Avisos da carteira", desligado por padrão.
- "Data com", "Pagamento" e "Fatos relevantes", ligados quando o mestre liga pela primeira vez.
- "Outros documentos", desligado quando o mestre liga pela primeira vez. Cobre relatório, informe, comunicado e o que mais a agenda classificar abaixo de fato relevante. Quando ligado, vira **um** aviso no dia ("3 documentos novos"), não um aviso por arquivo.
- Horário silencioso, padrão 22:00–08:00, interpretado em `America/Sao_Paulo`, não no fuso do aparelho. Trabalho que cair dentro da janela segura a notificação até o fim dela. Não acumula uma notificação por hora.
- Na Web, a seção explica que o aviso é do app Android. Sem interruptor que finja funcionar no navegador.

Carteira demo: interruptores podem ficar ligados, e o texto diz "A carteira demo não dispara aviso." Nenhum post.

## Texto da notificação

Sem `R$`, sem quantidade, sem preço, sem percentual da carteira. O título da projeção local às vezes carrega valor líquido; a notificação tira esse trecho.

| Tipo | Título | Corpo |
| --- | --- | --- |
| Data com | `Data com · PETR4` | O rótulo do provento, sem valor. Ex.: "JCP" |
| Pagamento | `Pagamento · PETR4` | O mesmo critério |
| Fato relevante | `Fato relevante · PETR4` | O assunto curto, sem valor |
| Resumo de documentos | `Documentos da carteira` | "3 documentos novos" |

`setVisibility`: privada. Na tela bloqueada, a versão pública é só "Evento da carteira", sem ticker. O ticker aparece com o aparelho desbloqueado.

Toque: abre Eventos. Data com e pagamento abrem a Agenda. Fato relevante e o resumo abrem Documentos. O voltar no celular cai na aba que já estava, como a rota de Eventos já faz.

## O que não muda

A frase de CORS das cotações, a frase de CORS do feed quando não há Worker, a falha de importação, o diálogo de restaurar a demo e o erro de formulário de lançamento continuam literais. O change `empty-state-humor` não entra nestes textos.

## Convívio com os changes irmãos

- `web-live-proxy`: se a URL existir, o trabalho pode pedir o ZIP do IPE por ela. Não registra o aparelho no Worker. Não há endpoint de push.
- `fii-documents`: fato relevante de FII usa o canal `cvm_fatos`. Relatório e informe só entram no resumo, e só se "Outros documentos" estiver ligado. O download grande obedece à regra de Wi-Fi daquele change.
- `empty-state-humor`: Config de aviso é instrução e erro de permissão, não estado vazio. Texto literal.

## Perguntas abertas para o Bruno

### 1. WorkManager ou FCM?

Isso decide se a lista de tickers sai do aparelho.

- **A — Recomendado.** WorkManager e notificação local. Sem Firebase, sem token, sem servidor. O Android pode atrasar, e a tela diz isso.
- **B.** FCM. O Worker guarda um token do aparelho e a lista de tickers, e manda o push quando vê documento novo.
- **C.** Os dois: local para data com, FCM para fato relevante.
- **D.** Nenhum aviso com o app fechado. Só o card do Resumo, que é o que está no ar.

**Recomendação:** A. Data com já está no snapshot, e documento é arquivo público que o aparelho pode puxar. B e C fazem o Worker conhecer a carteira, que é a fronteira que o app inteiro evita. D ignora o sim que você já deu para ter aviso.

### 2. A que horas a data com e o pagamento avisam?

O trabalho é diário e inexacto. O horário abaixo é o alvo, não um alarme no minuto.

- **A — Recomendado.** No próprio dia, na primeira janela depois das 8h em `America/Sao_Paulo`, já fora do horário silencioso. Se o trabalho só rodar no dia seguinte, aquele evento não é recuperado.
- **B.** Na véspera, por volta das 18h.
- **C.** Véspera e dia, dois avisos.
- **D.** Assim que o app for aberto, sem trabalho em segundo plano.

**Recomendação:** A. De manhã ainda dá para estar posicionado na data com. C duplica o aviso. D não cobre o app fechado. B avisa cedo, e quem quiser a véspera pode pedir para trocar a spec antes do código.

### 3. Um aviso por documento, ou um resumo?

Relatório gerencial de vários FIIs no mesmo dia enche a gaveta se cada arquivo vibrar.

- **A — Recomendado.** Cada fato relevante é um aviso no canal de importância alta. Os outros documentos do dia viram um único resumo no canal default, e só se o interruptor "Outros documentos" estiver ligado (ele nasce desligado).
- **B.** Um aviso por documento, de qualquer tipo.
- **C.** Tudo num resumo diário, inclusive fato relevante.

**Recomendação:** A. Fato relevante é o item que muda decisão. Relatório e informe são rotina mensal. C esconde o fato no meio do resumo.

### 4. A carteira demo avisa?

Os eventos de exemplo são fictícios. Um aviso deles parece evento real da Petrobras ou de um FII da demo.

- **A — Recomendado.** Não posta. O interruptor pode ficar ligado, e Config diz que a demo não dispara aviso. Vale a partir do snapshot importado.
- **B.** Avisa, com o prefixo "Demonstração" no título.
- **C.** Esconde a seção inteira enquanto `source.kind` é `demo`.

**Recomendação:** A. Dá para configurar antes de importar a carteira real, sem receber aviso de fixture. C também serve; A deixa a seção visível para você ver as opções.

### 5. Qual é o horário silencioso padrão?

O fuso da agenda já é `America/Sao_Paulo`. O silêncio usaria o mesmo fuso, mesmo com o telefone em outro.

- **A — Recomendado.** 22:00–08:00 em `America/Sao_Paulo`. O que cair dentro da janela espera o fim dela.
- **B.** 21:00–07:00, no mesmo fuso.
- **C.** Sem horário no app. Só o que o Android deixar o usuário fazer no canal.
- **D.** O fuso do aparelho, não o de São Paulo, no intervalo 22:00–08:00.

**Recomendação:** A. Combina com o aviso das 8h do dia do evento e com o fuso em que a data com já é calculada. C deixa o app postar de madrugada se o trabalho acordar nesse horário.

### 6. O toque abre qual tela?

- **A — Recomendado.** Eventos. Data com e pagamento abrem a Agenda; fato relevante e o resumo abrem Documentos.
- **B.** Sempre o Resumo, no card de próximos eventos.
- **C.** Sempre a Agenda, mesmo para documento.

**Recomendação:** A. O documento está no segmento Documentos. O Resumo só mostra três linhas e não substitui a lista.

### 7. A tela bloqueada mostra o ticker?

Ticker não é quantidade nem preço, mas revela uma posição.

- **A — Recomendado.** Visibilidade privada. Na tela bloqueada, só "Evento da carteira". O ticker aparece com o aparelho desbloqueado. Valor em reais não aparece nem desbloqueado.
- **B.** Ticker visível na tela bloqueada. Valor continua de fora.
- **C.** Na tela bloqueada, só o ícone do app, sem texto público.

**Recomendação:** A. Quem está do lado não lê o ticker, e você lê ao desbloquear, sem abrir o app. C é mais fechado e também é aceitável se você preferir zero texto na capa.
