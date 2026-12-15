# CNT-004 — Matriz de testes
Todos os casos abaixo são planejados, não resultados executados.
| ID | Cenário | Resultado esperado |
|---|---|---|
| L01 | PETR4 conhecido no mercado correto | Logo local correto |
| L02 | Mesmo ticker em mercados distintos | Sem colisão; desconhecido usa fallback |
| L03 | Caixa e espaços | Normalização consistente |
| L04 | Renda fixa genérica / emissor não comprovado | Nunca Nubank arbitrário |
| L05 | RDB Nubank com identidade comprovada | Logo correto |
| L06 | Cripto desconhecida | Nunca Bitcoin arbitrário |
| L07 | BTC / alias Bitcoin inequívoco | Logo correto |
| L08 | Emissor versus gestor/fundo | Sem associação indevida |
| L09 | SVG/PNG válido, ausente ou inválido | Render ou fallback sem exceção não tratada |
| L10 | Ticker vazio/desconhecido | Fallback neutro determinístico |
| L11 | Claro/escuro, 24/32/40 dp, texto 200% | Sem corte, contraste e semântica adequados |
| L12 | Rede bloqueada / bundle local | Sem requisição externa de logo |
| L13 | Manifesto e arquivos | Referências válidas, origem/licença/status explícitos |
| L14 | Consumidores legados | Compatibilidade e regressão |
| L15 | Galeria DEV | Dados sintéticos, ausente no build público |
Gates: dart format (arquivos alterados), flutter analyze, flutter test, golden tests aplicáveis, build Web pelo script oficial, Android DEV, openspec validate --all --strict, CI Build and Validate, revisão de licenças e Design QA. Registrar comando, SHA, ambiente, resultado e artefato; falha ou ausência de gate obrigatório impede READY FOR REVIEW. Não flexibilizar gates. Não usar dados pessoais.
