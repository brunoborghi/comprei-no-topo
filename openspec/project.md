# Comprei no Topo

## Context

Comprei no Topo is a personal investment portfolio for the Brazilian market. It is one Flutter application that ships as a website and as an Android APK from the same `lib/`. There is no backend and no account. The phone and the browser each keep their own copy of the portfolio.

The product replaces the day-to-day use of paid terminals (Investidor 10 Pro and Status Invest Bull): see the whole portfolio, compare each sleeve with its target, follow dividends, record trades, and put the result next to CDI, IPCA, IFIX, IBOV, and IVVB11.

The repository must stay free of personal financial data. `assets/initial_snapshot.json` is a fictional demo (Ações BR, FIIs, Renda Fixa, Previdência, Stocks EUA, Tesouro Direto, BDRs, and Cripto) so the app opens with a readable portfolio. A real snapshot is imported at runtime from the Config tab and stored locally.

## Vision

A private wealth screen that feels like a modern Brazilian broker app and that the owner controls completely. Numbers on screen are either the labeled demo or a file the user chose. Nothing is uploaded.

## Architecture

- **UI:** `CntAppShell` switches at 900px. Wider viewports get a fixed dark-navy sidebar. Narrower viewports get the mobile hero on Resumo and a bottom `NavigationBar` (Resumo, Carteira, Proventos, Lançamentos, Config). Tokens and shared widgets live in `lib/design_system/`.
- **State:** `AppState` in `lib/state.dart` holds one `Snapshot`, the USD/BRL rate, theme, and quote status. Widgets read it through `AppScope`.
- **Model:** `lib/models.dart` is the JSON schema. `Snapshot.fromJson` / `toJson` is the contract for the bundled demo, local persistence, and Config import/export.
- **Persistence:** conditional import in `lib/storage.dart`. Web uses `shared_preferences` (`comprei_no_topo_state_v1`). Android writes `comprei_no_topo_state.json` via `path_provider`, through a temp file and rename.
- **Startup:** load the local blob if it parses; otherwise load `assets/initial_snapshot.json` and save it locally. A corrupt local blob falls back to the demo and surfaces an error.
- **Benchmarks:** `assets/benchmarks_monthly.json` is a static monthly series from Feb/2020. It is not the user's broker history.
- **Logos:** 37 SVG/PNG files in `assets/logos/`, mapped in `lib/logos.dart`. Missing logos fall back to a monogram. No runtime logo fetch.
- **Live quotes:** optional Yahoo Finance refresh. Android sends a browser-like user agent. Web often fails on CORS; the UI says so and keeps snapshot prices.

Android application id: `com.compreinotopo.app`. Display name everywhere the user sees it: **Comprei no Topo**.

## Tech stack

- Flutter stable / Dart 3.14 (SDK `^3.14.3`, verified on Flutter 3.50)
- `material_ui` (Material 3), font **Plus Jakarta Sans** (bundled)
- `fl_chart` for allocation, dividend, and benchmark charts
- `flutter_svg` for logos
- `file_picker` for JSON import (`PlatformFile.readAsBytes`) and export (`FilePicker.saveFile`)
- `shared_preferences` (web) and `path_provider` (Android)
- `http` only for the explicit quote refresh
- `intl` with locale `pt_BR`

## Design guidelines

Keep the current fintech look. Do not introduce a second visual language.

- Dark canvas `#060B16`, cards `#0D1526`, hairline borders `#1C2840`, text `#E2E8F0`. Light canvas `#F4F7FB`, cards `#FFFFFF`, text `#0B1220`, secondary text `#334155`. Read these from `CntTheme`, not from a repeated hex in a screen.
- Sidebar and the Resumo hero stay on navy `#080E1C` in both themes (sidebar may wash to `#0A1428`). The emblem is **Pico + Ponto no Topo**: white rising line, emerald core, dot `#00E599`. Do not draw the letters CNT. `#00E599` is only that dot.
- Light theme exists (sidebar toggle and Config) and must keep WCAG AA. Gain text is `#10B981` on dark cards and `#047857` on light. Loss text is `#F43F5E` on dark and `#BE123C` on light. A label on an emerald fill (`#10B981`) uses `#06281C`, not white.
- Variação (price only) is an outline pill, weight 600. Rentabilidade (total return, with dividends) is a soft-filled pill with a 2px bar, weight 800. The hero reference keeps the date: "desde Mar/20".
- Accent roles stay stable: emerald for gains and primary actions, cobalt for charts and info, gold for income and goals, rose for losses and destructive actions, violet for previdência. Class colors in the light theme use the darker step in `CntTheme`.
- Numbers use tabular figures. Currency is `R$` with Brazilian grouping. USD positions convert at the snapshot or refreshed USD/BRL rate.
- Page gutter is 28px from 900px and 16px below that, on Resumo, Carteira, Proventos, Lançamentos and Config.
- Logos sit in a white rounded square. Do not tint or crop official marks.
- Cards are the unit of layout, not full-bleed tables, except the wide holdings table that already exists.
- Copy is Brazilian Portuguese. The demo must say it is a demo (`source.kind == "demo"` on the hero). After a real import, call the portfolio local, not a third-party product.

## Conventions

- New behavior goes through `openspec/AGENTS.md` before code.
- Parse money with `toD` (numbers or strings with a decimal comma). Do not throw on a missing optional field.
- A position in `renda_fixa` or `previdencia` is a balance, not a share count. Tesouro and quoted assets use quantity × price. USD positions are `currency: "USD"`.
- Class keys are the ids in `classOrder` (`fiis`, `acoes_br`, `renda_fixa`, `previdencia`, `stocks_eua`, `tesouro`, `bdrs`, `cripto`). The `source.classes[].assetClass` labels are the Portuguese names the loader maps (`Ações`, `FIIs`, `Stocks`, `Renda Fixa`, `Outros` for previdência, `Tesouro Direto`, `BDRs`, `Criptomoedas`).
- `idealPercent` is per asset and drives the buy suggestion. `classTargets` are the sleeve targets shown on Carteira. They are related but not the same number.
- Exports use `comprei-no-topo-YYYY-MM-DD.json` and include `clearExisting: true` plus the full snapshot. Round-trip through `toJson` / `fromJson` must preserve positions, trades, dividends, monthly totals, and goals.
- Do not add a network sync, login, or analytics SDK. Privacy is the product.
