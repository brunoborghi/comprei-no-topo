# Comprei no Topo

Carteira de investimentos local, num único codebase Flutter para **Web** e **Android**. A interface segue o visual de um app de wealth management (sidebar navy, Plus Jakarta Sans, logos reais, gráficos com `fl_chart`). Os números que abrem o app são uma **carteira demo**. O snapshot real entra em Config e fica só no navegador ou no aparelho — nunca no Git.

Substitui o fluxo pago do Investidor 10 Pro e do Status Invest Bull: patrimônio, classes e rebalanceamento, proventos, lançamentos e benchmarks, sem conta na nuvem.

## Rodar

Requer Flutter stable (o app foi verificado no 3.50, Dart 3.14).

```bash
flutter pub get
flutter analyze
flutter run -d chrome          # Web
flutter run -d android         # aparelho ou emulador
```

## Build

Os dois alvos saem do mesmo código:

```bash
flutter build web --release
flutter build apk --release --split-per-abi
```

- Web: `build/web`
- APKs por ABI: `build/app/outputs/flutter-apk/`

O workflow [`.github/workflows/build.yml`](.github/workflows/build.yml) roda `flutter analyze`, os dois builds e publica os artefatos.

## Dados

| Arquivo | O que é |
| --- | --- |
| `assets/initial_snapshot.json` | Carteira **demo**, fictícia, versionada de propósito |
| `assets/benchmarks_monthly.json` | CDI, IPCA, IFIX, IBOV, IVVB11 e a série de referência da carteira |
| `assets/logos/` | 37 logos SVG/PNG empacotados (sem rede, sem CORS) |

Importar, colar, exportar ou copiar JSON fica na aba **Config**. O export se chama `comprei-no-topo-AAAA-MM-DD.json`. Esse arquivo e qualquer `*.local.json` estão no `.gitignore`. Não commite carteira real.

Para regenerar só a demo: `python3 tool/make_demo_snapshot.py`.

## OpenSpec

Feature nova ou mudança de arquitetura começa em discovery, antes do código. O fluxo está em [`openspec/AGENTS.md`](openspec/AGENTS.md) e o contexto do produto em [`openspec/project.md`](openspec/project.md).
