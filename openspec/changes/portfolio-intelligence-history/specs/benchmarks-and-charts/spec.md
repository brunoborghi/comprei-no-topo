# Benchmarks and charts

## MODIFIED Requirements

### Requirement: Bundled monthly benchmarks

When `assets/benchmarks_monthly.json` parses, the app MUST chart the existing bundled reference series against CDI, IPCA, IFIX, IBOV, and IVVB11 as cumulative percent from the February 2020 base. The caption MUST name the public sources and MUST call the bundled Carteira line a reference series, not a live broker export. Separately, Portfolio Intelligence MUST compare observed portfolio performance from saved historical snapshots with available benchmark data only when the benchmark period and calculation basis can be aligned and disclosed. The app MUST NOT treat the bundled reference Carteira line as the user's actual portfolio history, MUST NOT interpolate missing portfolio observations, and MUST mark unavailable comparisons explicitly.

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
