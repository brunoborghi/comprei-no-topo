# CNT-007 — Matriz de testes proposta
| ID | Cenário / resultado esperado |
|---|---|
| A01 | 100 unidades custo 20 preço 25 provento unitário 2: NAV 2500 COST 2000 PNL_U 500 DY 8% YoC 10% |
| A02 | Aporte sem ganho; compra/venda interna não é fluxo externo |
| A03 | Venda parcial, custo baixado e taxas; reconciliar resultado realizado |
| A04 | Split e ajustes corporativos sem dupla contagem |
| A05 | BRL e moeda original, FX na data, ausência de FX => N/D |
| A06 | Denominador zero/negativo, NaN/infinito => status explícito |
| A07 | Pesos, top N, HHI, meta e universo elegível |
| A08 | Pagamento efetivo vs anunciado, duplicidade, bruto/líquido |
| A09 | Matriz ativo/mês: zero confirmado vs lacuna; totais reconciliados |
| A10 | DY/YoC carteira ponderados, não média simples; cobertura |
| A11 | Crescimento e média com períodos completos comparáveis |
| A12 | TWR com fluxos e avaliações; ausência de dados => N/D |
| A13 | XIRR sinais, datas, terminal, ausência/múltiplas raízes |
| A14 | Risco: alinhamento, variância zero, mínimo candidato 60 retornos sujeito a aceite |
| A15 | Cenários separados de fatos; sem sobreposição de renda |
| A16 | Paridade legado, divergências explicadas, tolerância documentada |
| A17 | Máscara: adapter de apresentação não invocado, sem valores/semântica/geometria |
| A18 | Imutabilidade, determinismo, ausência de rede e logs sensíveis |
| A19 | Regressão de todos os testes e goldens existentes sem atualização incidental |
| A20 | Format global, analyze, test, OpenSpec strict, Web e Android DEV/Release/AAB CI |
Casos P1/P2 sem implementação aprovada testam indisponibilidade, não simulam suporte. Fixtures sintéticas independentes do motor; tolerâncias e arredondamento explicitados.
