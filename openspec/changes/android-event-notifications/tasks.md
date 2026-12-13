# Tarefas

Ordem de implementação, depois que o Bruno aprovar esta proposta. Não misturar com o PR de discovery: aqui não se edita `lib/`, `web/`, `android/`, `pubspec.yaml` nem workflow. As dependências `workmanager` e `flutter_local_notifications` entram no PR de código, não agora.

Se `fii-documents` ainda não estiver implementado, o trabalho avisa data com, pagamento e fato relevante do IPE. Documento de FII passa a entrar quando aquele change existir, no mesmo canal.

## 1. Preferências e permissão

- [ ] Seção "Avisos" em Config, mestre desligado, subinterruptores no padrão da spec, horário silencioso 21:00–07:00 em `America/Sao_Paulo`. Data com e pagamento só depois das 08:00.
- [ ] Preferências no blob local, fora de `Snapshot.toJson()`.
- [ ] Android 13+: explicação do app e só então `POST_NOTIFICATIONS`. Negativa desliga o mestre e mostra frase literal.
- [ ] Ao voltar ao primeiro plano, permissão revogada desliga o mestre e cancela o trabalho.
- [ ] Web: texto de que o aviso é do Android, sem pedido de permissão do navegador.
- [ ] Teste de widget do diálogo e do mestre que volta a desligado.

## 2. Canais e texto

- [ ] Canais `carteira_datas`, `cvm_fatos` e `cvm_documentos` com os nomes e as importâncias da spec.
- [ ] Título e corpo sem `R$`, quantidade, preço ou percentual. Valor líquido que a projeção local tenha no título é removido.
- [ ] Visibilidade privada e versão pública "Evento da carteira".
- [ ] Toque abre Eventos no segmento certo.
- [ ] Demo posta com o prefixo "Demonstração" e a frase em Config diz isso. A primeira execução não despeja o histórico.
- [ ] Teste: uma data com de JCP não leva o valor líquido no texto da notificação.

## 3. Trabalho em segundo plano

- [ ] Trabalho periódico `cnt-event-check`, 24 h, sem alarme exato e sem serviço em primeiro plano.
- [ ] Data com e pagamento só se `occursOn` é hoje em São Paulo. Documento só na janela de 3 dias, e a primeira execução marca o passado como visto.
- [ ] Fato relevante individual. Outros documentos num resumo, só com o interruptor ligado.
- [ ] No máximo três data com e três pagamentos individuais por dia, em ordem alfabética de ticker. O restante vira um aviso "mais N … hoje". Na demo, esse aviso também leva "Demonstração". O toque abre a Agenda.
- [ ] RSS de notícia não é chamado pelo trabalho.
- [ ] Download de documento obedece à rede não medida para arquivo grande, como em `fii-documents`.
- [ ] Chaves do que já foi avisado fora do snapshot. Importar ou restaurar a demo apaga as chaves e não apaga os interruptores.
- [ ] Horário silencioso segura a postagem até o fim da janela.
- [ ] Teste de unidade do filtro de "hoje", da deduplicação e da ausência de RSS no trabalho.

## 4. Verificação

- [ ] `flutter analyze` e `flutter test` limpos.
- [ ] No Android 13+, ligar o aviso pede permissão; negar não deixa trabalho agendado.
- [ ] Com o app removido da tela recente, uma data com de fixture no dia corrente gera a notificação, e o toque abre a Agenda.
- [ ] Exportar JSON não contém a seção de avisos.
