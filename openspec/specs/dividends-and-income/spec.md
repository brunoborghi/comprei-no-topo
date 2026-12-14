# Dividends and income

## Purpose

Proventos tracks cash income separately from price variation: a monthly history for the charts, and an itemized list of dividends, JCP, and FII distributions.

## Requirements

### Requirement: Monthly history

The app MUST read `monthlyDividendsHistory` as year, month, and total in BRL. Proventos and the Resumo income cards MUST use that series for the accumulated total, the trailing twelve months that are not in the future, the monthly average of those twelve, and the yearly bars. Months MUST stay in calendar order.

#### Scenario: Trailing twelve months

- **GIVEN** a history that spans more than twelve months
- **WHEN** the user opens Proventos
- **THEN** the "últimos 12 meses" total sums only the last twelve months up to the current month

### Requirement: Itemized distributions

Each dividend MUST keep ticker, class, ex-date, pay date, type, type label, status, quantity, unit amount, gross amount, net amount, and currency. The list MUST be sortable by pay date descending and MUST filter by ticker or type label and by status. A status that starts with "pago" (any case) is paid; every other status is still to receive. Paid and pending totals MUST use net amount.

#### Scenario: Pending coupon

- **GIVEN** a dividend whose status is "A receber"
- **WHEN** the user filters to pending
- **THEN** that line is listed and is excluded from the paid total

### Requirement: Income goal

The screen MUST compare the trailing twelve-month average with `portfolio.targetMonthlyDividends` and show how much is still missing per month. The goal is edited only in Config.

#### Scenario: Halfway to the income goal

- **GIVEN** a target of R$ 4.500 per month and a trailing average of about half of that
- **WHEN** Proventos is visible
- **THEN** the goal card shows progress near 50% and the remaining reais per month

### Requirement: Demo history is not a broker file

The bundled demo MAY synthesize older monthly totals so the chart has a multi-year shape. Itemized demo dividends MUST be internally consistent with the monthly total of the year they belong to. The demo MUST NOT be described as an export from a paid terminal.

#### Scenario: 2026 demo year

- **GIVEN** the bundled snapshot
- **WHEN** 2026 monthly totals are compared with the net amount of 2026 dividends
- **THEN** each 2026 month equals the sum of its itemized net amounts
