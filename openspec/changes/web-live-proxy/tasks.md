# Tarefas

Ordem de implementação, depois que o Bruno aprovar esta proposta. Não misturar com o PR de discovery: aqui não se edita `lib/`, `web/`, `android/`, `pubspec.yaml` nem workflow.

O change `android-event-notifications` pode acrescentar busca agendada. Na hora de fundir as specs, essa busca não apaga a regra de que abrir a interface não busca sozinha.

## 1. Worker

- [ ] Criar `worker/` com o roteador `/v1/ipe` e `/v1/news`, allowlist, CORS, Cache API, limite de taxa e recusa de POST e de query `cnpj` no IPE.
- [ ] Bearer conferido contra segredo do Worker. Sem token no repositório e sem token na query.
- [ ] `/v1/ipe` devolve o ZIP sem interpretar o CSV. `/v1/news` devolve JSON de um ticker. 403 do Yahoo não apaga item do Google.
- [ ] Teste local do Worker (ou fixture gravado): host fora da allowlist não é buscado; pedido com corpo de snapshot recebe 405 ou 400.

## 2. Configuração no app

- [ ] Campos de URL e token em Config, vazios por padrão, em `settings` do blob local.
- [ ] Recusar URL que não seja `https` ou que traga usuário e senha.
- [ ] `Snapshot.toJson()` e o export de Config seguem sem URL, token, evento e notícia.
- [ ] Importar snapshot ou restaurar a demo não apaga URL nem token.
- [ ] Teste: round-trip do snapshot inalterado; blob de settings guarda a URL sem colocá-la no JSON exportado.

## 3. Cliente de atualização

- [ ] Web com URL vazia: frase literal de CORS do feed, zero pedido a intermediário, demo ou cache preservados.
- [ ] Web com URL e token: ZIP via `/v1/ipe`, notícias via `/v1/news`, oito maiores, concorrência 3.
- [ ] `If-None-Match` no ZIP. 304 mantém o lote `cvm-ipe`.
- [ ] 401, 429, rede e parse ruim mantêm o cache e usam status literal.
- [ ] Android com URL vazia continua direto na CVM e no RSS. Com URL, tenta o Worker e cai no direto se o Worker falhar.
- [ ] Abrir a interface não dispara busca.
- [ ] Teste: cripto com o maior valor não aparece na lista de pedidos; pedido de IPE não contém `cnpj` nem `positions`.

## 4. Verificação

- [ ] `flutter analyze` e `flutter test` limpos, inclusive o teste da demo.
- [ ] Na Web, sem URL, a atualização explica o CORS e a agenda de exemplo continua. Com URL de um Worker de teste, um fato relevante de fixture entra na agenda.
- [ ] Confirmar que a frase de cotação bloqueada do Yahoo não mudou.
- [ ] Confirmar que exportar JSON em Config não inclui o feed nem o token.
