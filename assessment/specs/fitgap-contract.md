# The fit/gap table must show what the API sends

## Spec

The fit/gap table reads `required_level` and `is_override` from each comparison row, but the API sends `expected_level` and never sends an override flag. The "Required" column is empty on every row and the pencil mark for human overrides never appears. The two services must agree on one row shape.

## Acceptance criteria

- Given a vacancy that requires level 4 for a skill and a candidate rated 2 by an assessor override of an AI rating of 3
- When the fit/gap report is built
- Then the row carries the required level 4, the effective candidate level 2 and an override flag set to true
- Given a rating nobody overrode
- Then the override flag is false
- Given a row exactly as the API sends it
- When the table is rendered
- Then the required level and the override mark are visible to the reader

## Design plan

Keep `expected_level` as the single name, since the model, the API, the vacancy screens and the PDF export already use it: the web type and the table follow it. The engine adds `is_override` from the override it already looks up. API spec in `api/spec/services/fit_gap/engine_spec.rb`, table test in `web/src/components/fitgap/ComparisonTable.test.tsx`, and the web tests run in CI.
