# CNT-001 — Revisão dos bloqueios

**Aceite pendente de Android DEV, CI e revisão dos deltas.** Este documento atualiza o [baseline original](cnt-001-baseline.md) em 0f7f6cc. A comparação remota reconfirmou main d728b2a e especificação eb7dbb6. As correções são locais.

## Resultados na branch codex/cnt-001-baseline

| Verificação | Evidência |
|---|---|
| OpenSpec 2.4.1 | `openspec validate --all --strict` passou em 7 specs e 3 mudanças. `openspec validate ux-ui-platform-modernization --strict` passou. |
| Dependências e análise | `flutter pub get --offline --enforce-lockfile` e `flutter analyze --no-pub` passaram, sem alteração do lockfile. |
| VM | `flutter test --coverage --no-pub --reporter expanded` passou em 78 testes, antes 73. LCOV da VM com 4.748/5.992 linhas (79,2%). |
| Chromium | `flutter test --no-pub --platform chrome --reporter expanded test/history_{web,analysis,widget,test}*.dart` passou em 14 testes. |
| Worker e CVM | `npm test` em worker passou nos 10 testes com Node 22.24.0 e 24.22.3. O teste de GET com corpo delega clone ao Request original e mantém verificações de 400, 405 e ausência de chamadas externas. `python3 tool/fetch_fii_extract.py --self-test` passou. |
| Web | `bash tool/build_web_release.sh` passou em Flutter 3.50.3, compilação em 63 s. O script usa `--no-web-resources-cdn`. Permanecem dois avisos de compatibilidade Wasm em image 4.3.0. |
| Android DEV | `flutter build apk --debug --split-per-abi --no-pub` saiu com 1, No Android SDK found. O resultado histórico da main não comprova a revisão. |
| CI | O job 152039701597 da especificação continua sem etapas disponíveis e não foi possível atribuir uma causa. Sem execução remota desta revisão. |

## Regressão e riscos

- Com o build servido em localhost, perfil novo, service workers desativados e todas as outras origens bloqueadas, o Chromium carregou a demo e criou estado local. As capturas de 1440×960, 800×1000 e 390×844 coincidiram byte a byte por SHA-256 com o controle original com acesso a recursos estáticos. Nenhuma interceptação forneceu CanvasKit. Ainda houve tentativas de fontes em fonts.gstatic.com, bloqueadas. O ensaio não verifica reabertura sem servidor de origem, ausência total de requisições, tema claro ou aparelho Android.
- `test/portfolio_baseline_test.dart` cobre compra ponderada, venda parcial e excedente, valor de mercado, saldo de renda fixa e previdência, cópia JSON independente, conversão USD e preservação da carteira após cancelamento e JSON inválido. addTransaction passou de 0/27 para 27/27 linhas executadas. Config:22–140 passou de 0/52 para 28/52. Seletor nativo, clipboard e restauração efetiva em dispositivo permanecem fora desse teste.
- Permanecem para decisão de domínio a segregação de pagamentos, câmbio inferido, identificação de carteira, concorrência das gravações, destino confiável do Worker e política de backup Android. Não houve alteração de fórmula, armazenamento, plugin, tela ou política de rede do domínio. A revisão não comprova eliminação desses riscos.

## Reconciliação

A base preserva os títulos dos requisitos e cenários anteriores. As sete introduções ganharam Purpose. Condições de aceitação extensas foram organizadas em cenários. A cópia ativa de add-brand-identity-and-design-system foi retirada após comparação integral com archive. Havia diferença apenas nas caixas de conclusão de tasks.md. O arquivo histórico permanece intacto, inclusive seu JPEG. Isso explica a passagem de 11 para 10 itens ativos.

O histórico retém os cenários originais de metas e benchmarks. A navegação de inteligência entra em ADDED. O pipeline de publicação usa seções de delta reconhecidas pela CLI, sem alterar workflows. A modernização propõe MODIFIED para contratos anteriores de marca, tema, shell, posição dos eventos e logos. Os acréscimos de renda e importação explicitam cobertura e confirmação. A validação estrutural não substitui revisão de produto. Não arquivar automaticamente.

## Continuidade

Revisar separadamente a normalização OpenSpec (c6b7ebb), o build Web (74211fe), os deltas (3e884c8) e os testes (d2d2662). Proposta de PR para codex/ux-ui-platform-modernization. Exigir execução bem-sucedida de Build and Validate na revisão candidata e comprovação do APK DEV. Manter a validação em aparelho separada do build. Não iniciar CNT-002 até aceite e integração revisada. Para desfazer, reverter os commits correspondentes em ordem inversa.


## Homologação do mantenedor — 2026-12-15
CNT-001: reconciliação técnica aceita com ressalvas; CI integrada e builds Android comprovados, homologação visual em aparelho permanece gate de entrega. CNT-002: FL Chart aprovado como motor definitivo desta onda, sem troca de dependência; Android GPU real, TalkBack, retenção prolongada e tamanho/licenças de distribuição permanecem validações de entrega, não evidências concluídas. CNT-007: metodologia v1 de cnt-007.md aprovada integralmente, incluindo universo, janelas, deduplicação, FX, cobertura, precisão e N/D; sem aprovação de fórmulas futuras ou dados insuficientes. Ownership paralelo aprovado: preservar interfaces públicas de intelligence.dart consumidas por resumo.dart; rentab.dart reservado ao integrador. PR #19 autorizada somente após CI e revisão aprovadas. Fixar SHA comum após merge; sem deploy. Nenhum gate de teste pode ser marcado aprovado sem evidência.
