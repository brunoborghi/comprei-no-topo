# Histórico local

O histórico v1 é independente do estado ativo. Na primeira abertura sem histórico, começa vazio. Arquivos ilegíveis ou com outra versão bloqueiam gravações. Preserve o original para recuperação. Não há expiração. Excluir uma captura diária não reabre a data no aparelho.

Na abertura ou retomada, a captura que depende de cotações aguarda a atualização explícita. O botão manual solicita uma nova atualização quando necessário. O horário de mercado do provedor precisa estar nos últimos 15 minutos, inclusive para USD/BRL. Ativos sem fonte usam o saldo informado. Quando há indicação de mercado fechado, o valor do ativo e o total ficam indisponíveis. A cópia de origem conserva os campos originais para auditoria.

O navegador usa localStorage com Web Locks em contexto seguro. O alerta usa a estimativa da origem e um limite conservador de 4 MiB para armazenamento local. No Android, o arquivo fica em noBackupFilesDir. O alerta reserva espaço para gravação temporária. Limpar dados do navegador ou desinstalar o aplicativo pode apagar o histórico. Exporte para um destino privado local. Os arquivos não são criptografados.

## ZIP para Excel

UTF-8 com BOM, separador ponto e vírgula, decimais com vírgula e campos vazios para valores indisponíveis. Texto que começa como fórmula recebe apóstrofo. Cada captura repete suas próprias listas completas. Não some transações ou proventos de capturas diferentes.

| Arquivo CSV | Colunas e unidades |
| --- | --- |
| snapshots | id estável, instante UTC, dia local, fuso e deslocamento em minutos, origem, estado e exceções, BRL por USD, patrimônio e moeda |
| positions | snapshot_id e índice na captura, classe, ticker, quantidade, média e preço na moeda indicada, valor em BRL, alocação, variação de preço e retorno em % |
| transactions | snapshot_id e índice, data, classe, ticker, tipo, quantidade, preço, total e moeda |
| dividends | snapshot_id e índice, datas ex e de pagamento, classe, ticker, tipo, situação, bruto, líquido e moeda |
| monthly_dividends | snapshot_id, ano, mês, total e moeda |
| benchmarks | start_id e end_id das capturas consecutivas, índice, retorno percentual e base mensal |

Os IDs de captura remetem a snapshots.id. A comparação usa a razão entre fatores acumulados em dois fins de mês com série completa. A variação patrimonial inclui fluxos e efeito cambial. O gráfico de referência do Resumo permanece separado.
