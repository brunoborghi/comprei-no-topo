# Avisos no Android para datas e documentos da carteira

Discovery only. Este change não altera `lib/`, `web/`, `android/`, `pubspec.yaml` nem workflows. A implementação começa depois de um sim do maintainer, como manda `openspec/AGENTS.md`.

O calendário que já está no ar não avisa com o app fechado. Bruno confirmou que quer aviso no Android para data com, pagamento e documentos da CVM (fatos relevantes e o restante que a agenda passar a guardar).

## Problema

Data com e pagamento já nascem do snapshot, sem rede. Fato relevante chega quando alguém aperta atualizar. Com o app fechado, nada disso toca o aparelho. O card "Próximos eventos" só existe com a tela aberta.

## Resultado para o usuário

No Android, Bruno liga os avisos em Config. O sistema pede a permissão uma vez (Android 13+). No dia da data com ou do pagamento, na primeira janela depois das 8h, e quando entra documento novo da CVM, o aparelho mostra uma notificação local mesmo com o app fechado. O toque abre Eventos. A Web não ganha push. A carteira demo também avisa, com o prefixo "Demonstração".

## Objetivos

- Aviso local, sem FCM e sem servidor que guarde token de aparelho ou lista de tickers.
- Trabalho em segundo plano (WorkManager) que lê o snapshot local e, só se o aviso de documento estiver ligado, busca documento novo nas regras de rede do change `fii-documents` e do IPE que já existe.
- Permissão `POST_NOTIFICATIONS` só no momento de ligar o aviso, com texto de explicação antes do diálogo do sistema.
- Três canais, interruptores por tipo, horário silencioso e deduplicação.
- Nada de valor, quantidade ou preço no texto da notificação.
- Horário silencioso 21:00–07:00 em `America/Sao_Paulo`. Data com e pagamento continuam esperando as 8h, que já está fora dessa janela.

## Fora de escopo

- Push na Web, e-mail e digest por mensagem.
- FCM, Firebase e qualquer remetente remoto.
- Aviso de manchete de notícia. O RSS continua no botão de atualizar.
- Esconder o aviso na carteira demo. A demo avisa, com o prefixo "Demonstração", nas mesmas regras de dia e de deduplicação.
- `SCHEDULE_EXACT_ALARM` e serviço em primeiro plano só para furar o Doze.
- Mandar a carteira a um Worker para ele decidir o push. O change `web-live-proxy` não vira backend de notificação.
- Reescrever a frase de cotação bloqueada nem os diálogos de importação e de restauração.

## Limites de escopo

- Um codebase. O trabalho em segundo plano é Android. Na Web, Config explica que o aviso é do app Android, e o card do Resumo continua sendo o lembrete dentro do site.
- O único JSON de carteira no Git continua sendo `assets/initial_snapshot.json`.
- Identidade do aviso (o que já foi mostrado) fica num blob local, irmão do feed, fora de `Snapshot.toJson()`. Importar ou restaurar a demo apaga essa identidade, para um ticker repetido na carteira nova poder avisar de novo. Os interruptores ficam: são preferência do aparelho.

## Capacidades

- `events-calendar-and-news` — requisitos novos de aviso, permissão, canal e trabalho agendado. Delta em `specs/events-calendar-and-news/spec.md`.

O requisito que impede a abertura da interface de buscar sozinha continua valendo. O trabalho agendado é outro gesto, e só existe com o aviso ligado.

## Critérios de sucesso

- Com os avisos desligados, não há canal pedindo permissão na primeira abertura, e não há trabalho agendado.
- Ligar o aviso no Android 13+ explica o motivo e só então pede `POST_NOTIFICATIONS`. Negar deixa o interruptor desligado e uma frase literal.
- No dia de uma data com de posição ativa, com o app fechado e fora do horário silencioso, aparece uma notificação sem valor em reais. O toque abre a agenda.
- Fato relevante novo, ainda não avisado, gera notificação no canal de fatos. O mesmo documento não avisa de novo.
- Carteira demo posta notificação com o título começando em "Demonstração", no dia do evento, e não despeja o ano inteiro na primeira execução.
- No máximo três data com e três pagamentos individuais por dia. O restante daquele tipo vira um aviso com "mais N" e "hoje". Dezesseis pagamentos no mesmo dia viram três avisos e um "mais 13".
- RSS de notícia não roda dentro do trabalho agendado.
- Exportar o snapshot não inclui preferência de aviso nem a lista do que já foi mostrado.
