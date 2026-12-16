# VCX-002 · Governança do Design System

Baseline bce9a163e5ca9f5ad80f828a08df720914a14e2e095a34804706361e6c5de5a1. Sem diferenças em lib ou test contra 17e17a8. O mantenedor dispensou a espera pelas execuções 49766532571 e 49766659331 durante Android DEV. Os 156 PNG de VCX-001 passaram em sha256sum -c SHA256SUMS.

## Integração antes da edição

INT-002 (codex/int-002-preferences) e INT-003 (codex/int-003-data-lifecycle) estavam em df58d245b2c835dfc8e1dc15490d3d89628c7c6354293f2aa6761b8e9311a697. Git diff contra o baseline vazio em main, privacy_export, state e storage. Coordenação por comparação de branches e delimitação de escopo, sem contato externo. INT-002 mantém preferência e persistência. INT-003 mantém confirmação e geração dos arquivos. VCX-002 cuida da montagem da raiz e apresentação de ProtectedHome. O Navigator continua descartável. Apenas destino, segmento de Eventos e recolhimento do menu sobrevivem à troca de máscara.

As duas execuções do baseline concluíram com sucesso após o início autorizado. [450](https://github.com/brunoborghi/comprei-no-topo/actions/runs/49766532571) e [451](https://github.com/brunoborghi/comprei-no-topo/actions/runs/49766659331).

## G1 e G2

Implementação 881b660b490e67185ec23b0cf75b2e671d96f4b6420fd3cb781cd784ae54b7e9 e ajuste de largura para texto ampliado 37e165171fd1e577c150b622674395efaa5ea1e9f4d63cf6eb9b3dd2a9683bf8.

- O cabeçalho em lib/design_system/cnt_header.dart mede o título IBM Plex Sans 26/34 e coloca o texto em outra linha quando necessário. A marca usa os SVGs oficiais locais. A ação de privacidade tem área mínima de 48 dp, estado semântico e tooltip. O botão Voltar usa o componente da plataforma. O controle redundante de Configurações foi retirado na integração do cabeçalho. A estrutura da página não mudou.
- Lucide local 1.93.0 com traço 1,75, ações de 20 e navegação de 24 dp. A licença existente cobre os novos SVGs. Sidebar de 240 a 352 dp conforme a escala. O primeiro ensaio mostrava quebras dentro de palavras a 200%. Controles com raio 8, painel com raio 12 e padding 16. O gutter histórico continua em 16/28.
- A chave de MaterialApp descarta pilha, overlays e mensagens. CntNavigationState guarda somente destino, intenção de Inteligência, segmento de Eventos e menu recolhido. Detalhes financeiros temporários e rascunhos do editor são descartados. CntShellScope mantém as entradas de Eventos e Inteligência. A máscara usa AppState.setMasked e PrivacyGuard.present antes de montar a pilha, o painel financeiro e as páginas de detalhe. A origem da carteira e o recado de cotações não aparecem na lateral protegida.
- O modo protegido oferece relatórios e mantém a confirmação individual para dados reais. Nenhuma mudança de esquema, cálculos, modelos, state ou storage.

## Comparação

[Matriz de 168 pares](matriz.csv) e [SHA-256 dos 264 arquivos](SHA256SUMS). Flutter Test Linux 3.50.3, Dart 3.14.3, DPR 1, fontes locais e AppState.preview com assets/initial_snapshot.json. Mensagem sintética SENTINELA cotação para detectar vazamento. A captura usa RepaintBoundary do aplicativo. Os 96 PNG anteriores foram obtidos no checkout separado do baseline com o mesmo procedimento, usando setMasked(false) antes da navegação e voltar do sistema em Eventos. Com máscara ligada só havia uma raiz por largura, tema e escala. A matriz referencia essa imagem nas sete comparações correspondentes. As posições de rolagem da lateral podem variar depois da reconstrução.

Para repetir as capturas atuais, execute `flutter test --dart-define=VCX_CAPTURE=/tmp/vcx test/vcx/header/shell_test.dart`. Para conferir os arquivos, execute `sha256sum -c SHA256SUMS` nesta pasta.

| Exemplo | Antes | Depois |
|---|---|---|
| 390, claro, 100%, Início | [abrir](antes/390-light-100-off-home.png) | [abrir](depois/390-light-100-off-home.png) |
| 800, escuro, 200%, Eventos protegido | [abrir](antes/800-dark-200-on-root.png) | [abrir](depois/800-dark-200-on-events.png) |
| 1440, escuro, 200%, Proventos | [abrir](antes/1440-dark-200-off-income.png) | [abrir](depois/1440-dark-200-off-income.png) |

O teste de contraste usa luminância sRGB de textPrimary sobre surfaceCard. Razões de 18,42 no claro e 14,90 no escuro para o título e a ação habilitada. O teste mede a menor dimensão do botão de máscara em cada cenário. Estas medições não certificam todos os controles, estados compostos ou gráficos do aplicativo.

Seis goldens N11 comparados lado a lado em 420, 800 e 1100 nos dois temas. O cenário passa a desativar explicitamente a máscara para testar Configurações. Foram aceitas as diferenças de cabeçalho, deslocamento do conteúdo, ícones e painel financeiro da sidebar desmascarada. Os demais goldens ficaram intactos.

## Execução e limites

- Format nos 17 arquivos Dart alterados sem diferenças. Flutter analyze sem apontamentos. Suíte completa com 210 testes aprovados iniciada em 881b660. Após ajustar a largura, 24 testes de test/vcx e test/privacy_test.dart passaram novamente, incluindo a captura de todas as combinações. Nenhum overflow reportado na matriz.
- Cobertura de Mais, rail, sidebar recolhida e expandida, foco, Escape, retorno a Proventos, /?tab=2&view=eventos, Agenda e Documentos repetido, Inteligência, modal e snackbar abertos, falha na carga, sentinelas offstage, semântica, geometria e exportação. Reinício exercitado por releitura da preferência em memória. Não houve encerramento de processo em aparelho.
- Web release JavaScript com recursos locais concluída. Verificação opcional de Wasm apontou avoid_double_and_int_checks em image 4.3.0. A repetição após o ajuste usou --no-wasm-dry-run. OpenSpec validate ux-ui-platform-modernization --strict aprovado.
- Android DEV local interrompido por ausência do Android SDK. Acompanhar o passo Android DEV APK de Build and Validate no SHA da PR. Não há validação em aparelho, TalkBack, inspeção manual de todos os pares nem certificação de contraste de todas as páginas. A matriz usa o snapshot demo, sem uma segunda série visual isolada de carteiras vazias. O aceite visual permanece aberto.
