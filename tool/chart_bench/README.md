# CNT-002 · POC de linhas

Esta ferramenta prepara um projeto Flutter descartável em `build/chart_bench`. A raiz da carteira mantém o próprio pubspec, lockfile e código. O Android da POC usa `dev.compreinotopo.chart_bench`, distinto das instalações reais e DEV. Não importe arquivos de carteira. Todas as amostras são sintéticas e determinísticas.

## Preparação

Na raiz do repositório, com Flutter 3.50.3 e Dart 3.14.3, use Bash. A pasta de saída deve estar livre ou conter apenas a POC gerada. O bootstrap gera o scaffold oficial, copia as fontes e testes desta pasta e exige o lockfile. Repita-o após alterar as fontes. A análise isolada roda também em `.github/workflows/chart-bench.yml`.

```sh
bash tool/chart_bench/prepare.sh
cd build/chart_bench
flutter analyze --no-pub
flutter test --no-pub
```

## Web

No diretório gerado, compile com os dois motores e inicie a coleta a partir da raiz. O coletor requer Python 3.10+, Playwright Python e Chromium. Use CHROME_EXECUTABLE para indicar outro caminho de Chromium.

```sh
flutter build web --no-pub --release --no-web-resources-cdn --dart-define=BENCH_AUTO=true
cd ../..
python3 tool/chart_bench/web_bench.py > build/cnt002-web.log
grep '^{' build/cnt002-web.log > build/cnt002-web.jsonl
python3 tool/chart_bench/summary.py build/cnt002-web.jsonl
```

O script usa um servidor efêmero restrito a localhost. Intercepta o console, bloqueia origens externas e exige os 18 resultados. Cada registro contém o motor, comprimento original e quantidade de gráficos, seis listas de latências em microssegundos, intervalos requestAnimationFrame em milissegundos e heap JS em bytes antes e depois do GC. O resumo usa posto mais próximo, sem interpolar percentis.

## Android e interação manual

No projeto gerado, use um dispositivo de teste para as medições em profile e mantenha o aparelho conectado durante toda a execução.

```sh
flutter run --profile --no-pub --dart-define=BENCH_AUTO=true -d DEVICE_ID
```

O app emite 18 linhas `CNT002 {…}` e termina com `CNT002_DONE`. A coleta automatizada por adb usa somente o emulador descartável definido no workflow. Os dados de memória específicos do Android são PSS do processo em KiB. O modo de avaliação interativa usa `flutter run -d DEVICE_ID` sem BENCH_AUTO. Use Exibir, escolha um motor, navegue pelas amostras com setas ou botões, toque em uma série, teste Zoom e Deslocar e acione Ocultar. Verifique com TalkBack e em rotação se a leitura anunciada acompanha a seleção e se ao ocultar não restam valores ou formas no gráfico. O modo manual usa quatro gráficos de 365 pontos. A matriz completa é automática.

Consulte a [metodologia e as limitações](../../openspec/changes/ux-ui-platform-modernization/cnt-002-web.md) antes de comparar os números.
