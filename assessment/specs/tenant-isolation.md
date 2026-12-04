# Portfolio endpoints must respect tenant boundaries

## Spec

Portfolio, fit/gap and override endpoints look records up by id without scoping to the caller's organisation. Any authenticated assessor can read, export or overwrite another organisation's candidate data by guessing an id. The endpoints must resolve records only inside the caller's own organisation and answer 404 otherwise.

## Acceptance criteria

- Given a portfolio owned by organisation B
- When an assessor of organisation A requests its export or its fit/gap report
- Then the response is 404 and no data is returned
- Given a rating owned by organisation B
- When an assessor of organisation A submits an override for it
- Then the response is 404 and no override is stored
- Given the same requests made by organisation B itself
- Then they still succeed

## Design plan

Scope the lookups in the portfolio, portfolio-skill and fit/gap controllers through the owning session's organisation. Request specs in `api/spec/requests/tenant_isolation_spec.rb` cover both sides: the owner succeeds (control) and the other organisation is refused. No schema change.
