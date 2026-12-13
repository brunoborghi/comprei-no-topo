# OpenSpec — discovery before code

Comprei no Topo does not take a feature straight to a pull request. Discovery is the spec, and the spec is what gets implemented.

## When this applies

Create a change before coding when the work does any of the following:

- adds or changes a user-visible feature
- changes navigation, data model, storage, import/export, or calculations
- adds a dependency, a platform target, or a new architectural boundary

A typo, a comment, or a mechanical rename does not need a change folder. If you are unsure, write the proposal. It is short.

## 1. Discover

Pick a `change-id` in kebab-case (`rebalance-by-class`, `b3-trades-import`). Create:

```
openspec/changes/<change-id>/
  proposal.md    required — why, what, and what is out of scope
  tasks.md       required — ordered implementation checklist
  design.md      optional — only when the approach has a real tradeoff
  specs/<capability>/spec.md   delta for each capability this change touches
```

`proposal.md` states the problem, the user outcome, the capabilities affected, and explicit non-goals. Do not include private portfolio data, account numbers, or a real snapshot.

Delta specs use the same shape as the baseline specs in `openspec/specs/`: each requirement is a "MUST" / "MUST NOT" statement plus at least one scenario (`GIVEN` / `WHEN` / `THEN`). Mark each requirement `ADDED`, `MODIFIED`, or `REMOVED`.

## 2. Get approval

Stop after the change folder exists. Do not start `lib/` edits, asset changes, or workflow edits for that feature until the proposal is approved. Approval is a yes on the proposal from the maintainer. Questions that change scope go back into `proposal.md`, not into code.

## 3. Implement

Work through `tasks.md` in order. Check items off as they land. Behavior that contradicts the delta spec is not done. Keep personal financial data out of the diff: the only portfolio JSON in Git is the labeled demo at `assets/initial_snapshot.json`.

## 4. Archive

When the change is merged (or the maintainer accepts it as done):

1. Fold the delta into the matching file under `openspec/specs/<capability>/spec.md`.
2. Move the whole change directory to `openspec/changes/archive/<change-id>/`.
3. Leave `openspec/changes/archive/.gitkeep` in place so the archive directory stays.

Archived changes are history. Do not edit them to match later work; write a new change.

## Guardrails

- One codebase, Flutter, Web + Android. Do not split a second app.
- Quotes, logos, and benchmarks that ship in the binary stay offline-capable. Live quotes are an explicit refresh, and the web build must keep working when Yahoo Finance blocks the browser.
- Config import/export reads and writes the snapshot schema in `lib/models.dart`. A new field is a spec change.
- Do not commit `build/`, signing keys, `android/key.properties`, `*.local.json`, or exported `comprei-no-topo-*.json` files.
