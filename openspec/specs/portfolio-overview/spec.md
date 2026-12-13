# Portfolio overview

The Resumo screen is the home of the portfolio: total wealth, progress toward the goal, a short reading of performance, and the cards that explain where the money is.

## Requirements

### Requirement: Local snapshot boots the app

The app MUST load the last saved snapshot from device or browser storage when that JSON parses. When nothing is saved, or the saved JSON is invalid, it MUST load `assets/initial_snapshot.json`, persist that result, and continue. An invalid local blob MUST surface a short error and MUST NOT block the demo from opening.

#### Scenario: First launch

- **GIVEN** no local snapshot
- **WHEN** the app finishes loading
- **THEN** Resumo shows the bundled portfolio, including its name, patrimônio, and goals

#### Scenario: Corrupt local data

- **GIVEN** stored JSON that is not a snapshot
- **WHEN** the app starts
- **THEN** the bundled snapshot is shown and the user is told the local data was replaced

### Requirement: Demo data is labeled as demo

While `source.kind` is `demo`, the mobile hero MUST say the portfolio is fictional demo data. After a successful import of a snapshot whose source is not `demo`, the hero MUST describe the portfolio as local to the device instead of as a third-party terminal.

#### Scenario: Bundled demo

- **GIVEN** the bundled snapshot
- **WHEN** Resumo is visible
- **THEN** the hero subtitle states that the figures are demo data

### Requirement: Wealth summary

Resumo MUST show patrimônio in BRL, progress against `portfolio.targetPatrimony`, price variation, and the reference return since March 2020 when `assets/benchmarks_monthly.json` loads. It MUST show the top five positions by market value, sleeve allocation, invested-capital versus current wealth, the two goals (patrimônio and average monthly dividends), and an aporte suggestion for the configured monthly contribution.

#### Scenario: Goal progress

- **GIVEN** a snapshot with a positive target patrimônio
- **WHEN** Resumo is visible
- **THEN** the progress bar is current wealth divided by that target, clamped for display, and the remaining amount is shown in BRL

### Requirement: Responsive shell

Viewports at least 900px wide MUST use the dark-navy sidebar, the CNT emblem, the title "Comprei no Topo", and the section menu. Narrower viewports MUST use the bottom navigation with Resumo, Carteira, Proventos, Lançamentos, and Config, and MUST show the hero at the top of Resumo. The web build MUST honor `?tab=` from 0 to 4 on first load.

#### Scenario: Narrow layout

- **GIVEN** a viewport under 900px
- **WHEN** the user opens the app
- **THEN** the bottom navigation is visible and the sidebar is not

### Requirement: Theme

The user MUST be able to switch between the dark navy theme and the light theme from the sidebar and from Config. The choice MUST persist in the local snapshot settings.

#### Scenario: Persist theme

- **GIVEN** the user selects the light theme
- **WHEN** the app is opened again on the same browser or device
- **THEN** the light theme is still selected
