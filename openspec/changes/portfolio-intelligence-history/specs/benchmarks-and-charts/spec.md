## MODIFIED Requirements

### Requirement: Bundled monthly benchmarks

When `assets/benchmarks_monthly.json` parses, the app MUST chart the existing bundled reference series against CDI, IPCA, IFIX, IBOV, and IVVB11 as cumulative percent from the February 2020 base.

#### Scenario: Observed comparisons

- **GIVEN** saved observations with or without matching index dates
- **WHEN** the user compares performance
- **THEN** The caption MUST name the public sources and MUST call the bundled Carteira line a reference series, not a live broker export. Separately, Portfolio Intelligence MUST compare observed portfolio performance from saved historical snapshots with available benchmark data only when the benchmark period and calculation basis can be aligned and disclosed. The app MUST NOT treat the bundled reference Carteira line as the user's actual portfolio history, MUST NOT interpolate missing portfolio observations, and MUST mark unavailable comparisons explicitly.

#### Scenario: Benchmark headline

- **GIVEN** the benchmark asset loads or fails
- **WHEN** Resumo displays its reference return
- **THEN** The user MUST be able to toggle series and switch the window (12 months, 36 months, 60 months, and the full series). The caption MUST name the public sources and MUST call the Carteira line a reference series, not a live broker export.

The headline "desde Mar/2020" on Resumo MUST use the last Carteira point of that file when the file loads, and the portfolio's own price-based return otherwise.

#### Scenario: Benchmark file present

- **GIVEN** a valid benchmarks file whose Carteira series ends at a known percent
- **WHEN** Resumo is visible
- **THEN** the return-since-March-2020 figure equals that ending percent

#### Scenario: Benchmark file missing or invalid

- **GIVEN** the benchmarks asset cannot be parsed
- **WHEN** the app finishes loading
- **THEN** the rest of the portfolio still opens and the headline return falls back to the cost-weighted snapshot return

#### Scenario: Bundled benchmark remains a reference

- **GIVEN** a valid bundled benchmark file
- **WHEN** the existing benchmark chart is displayed
- **THEN** the bundled Carteira line remains labeled as a reference series

#### Scenario: Compare actual observed history

- **GIVEN** at least two actual portfolio snapshots and benchmark observations that support a disclosed comparison period
- **WHEN** the user opens benchmark comparison in Portfolio Intelligence
- **THEN** the app compares the observed portfolio result with the available benchmark result and identifies the period and calculation basis

#### Scenario: Benchmark data unavailable or not alignable

- **GIVEN** benchmark data is missing or cannot be aligned with the selected snapshot period
- **WHEN** the comparison is displayed
- **THEN** the app marks the benchmark comparison unavailable instead of estimating or fabricating a result
