# Tarefas

Ordem de implementação, depois que o Bruno aprovar esta proposta. Não misturar com o PR de discovery: aqui não se edita `lib/`, `web/`, `android/`, `pubspec.yaml` nem workflow.

Se o Bruno trocar uma linha na aprovação, a tabela da spec muda antes do código. Não implementar a tabela e a alternativa ao mesmo tempo.

## 1. Regra do componente

- [ ] Atualizar o contrato de `CntEmptyState`: título nomeia o vazio; segunda linha pode ser o humor leve da tabela; erro não usa esse widget para piada.
- [ ] Atualizar o comentário do arquivo, que hoje diz "Sem piada."
- [ ] Não mudar ícone, padding, raio nem cor do componente.

## 2. Textos

- [ ] Aplicar a tabela da spec em Carteira, Lançamentos, folha do ativo, Proventos, aporte, card de próximos eventos e nos três segmentos de Eventos.
- [ ] Separar filtro vazio de lista vazia em Carteira, Lançamentos e Proventos.
- [ ] `docs-cache`, `noticias-vazia`, `classe-sem-protocolo` e `serie-grafico` usam a segunda linha de humor e o botão da tabela. O botão dispara a atualização, limpa o filtro ou religa as séries.
- [ ] Falha do botão de atualizar continua no status literal de CORS. Não repetir essa frase dentro do vazio.
- [ ] Não editar a frase de CORS do Yahoo, a frase de CORS do feed, o diálogo de restaurar a demo, a falha de importação nem a validação do formulário de lançamento.

## 3. Testes

- [ ] Widget da Carteira: busca sem resultado mostra a segunda linha de `carteira-busca`.
- [ ] Widget de Lançamentos e de Proventos: com filtro e sem filtro, as frases não se cruzam.
- [ ] `eventos_page_test`: títulos "Nenhum evento futuro na carteira" e "Nenhum evento com esse filtro." permanecem; assert da segunda linha nova; classe sem protocolo asserta "O topo não insiste." e o botão "Ver outras classes".
- [ ] Um teste de importação sem `positions` continua exigindo a frase literal do snapshot.
- [ ] Um teste ou assert existente da frase de CORS do Yahoo permanece igual.

## 4. Verificação

- [ ] `flutter analyze` e `flutter test` limpos.
- [ ] No navegador, tema claro e escuro: busca da Carteira sem resultado, Proventos num status sem linha, card do Resumo se não houver evento futuro, e Agenda com filtro impossível.
- [ ] Confirmar que restaurar a demo ainda mostra o aviso de perda de lançamento, sem trocadilho.
