# 02. The quality system

## What it is

Two halves, both small on purpose.

1. **A workflow gate** that stops a change from moving on until it carries its inputs: a linked spec with acceptance criteria and a design plan, and a test that changed with the code.
2. **A test and CI net** that goes red by itself on the defects found in `01-audit.md`, and that the fixes turned green.

Nothing here needs a person to remember to run it. The gate runs on every pull request, the CI runs on every push and pull request, and the repository rules make three of those checks required before a pull request can be merged.

## The workflow gate (Definition of Ready / Done)

| Piece | Where | What it does |
|---|---|---|
| Pull request template | `.github/pull_request_template.md` | Asks for the spec link, what changed and why, and the Ready and Done checklists |
| Gate check | `.github/workflows/gate.yml`, `scripts/check-ready.mjs` | Reads the pull request text and the diff and reports READY or BLOCKED in a table |
| Spec format | `assessment/specs/TEMPLATE.md` | `Spec`, `Acceptance criteria` (Given / When / Then), `Design plan` |
| Required checks | repository ruleset `protect-main` | `Inputs and proof present`, `API specs (Rails)` and `Web build (TypeScript + Vite)` must pass |

The gate checks four things:

| Check | Fails when |
|---|---|
| `spec-linked` | The description does not link an existing file under `assessment/specs/` |
| `spec-complete` | The linked spec lacks a `Spec` section, `Acceptance criteria` with Given / When / Then, or a `Design plan` |
| `tests-with-code` | Application code changed under `api/` or `web/src/` and no test file changed |
| `no-test-weakened` | A test file was removed, or a skip or `only` marker was added (`xit`, `skip`, `pending`, `.only` and similar) |

`tests-with-code` and the spec checks do not apply to a change that touches no application code, so documentation and CI changes are not blocked by bureaucracy.

The pull request text is passed to the script through an environment variable, never interpolated into a shell command, and the actions are pinned to commit hashes.

### Shown working

- [PR #1](https://github.com/MasaYama03/masahiro-spec2ship/pull/1) carried a spec and tests. Gate: READY. Merged, with the red commit and the fix commit kept apart.
- [PR #2](https://github.com/MasaYama03/masahiro-spec2ship/pull/2) changed application code with no spec and no test. Gate: BLOCKED on `spec-linked`, `spec-complete` and `tests-with-code`. Closed without merging. Its API specs still passed, which shows nothing covered the behaviour it removed.

## The test and CI net

| Layer | What | Where |
|---|---|---|
| API request specs | Tenant isolation, login organisation, candidate end of session | `api/spec/requests/` |
| API service specs | Confidence from coverage, fit/gap row shape | `api/spec/services/` |
| API boot specs | Eager loading and the production environment | `api/spec/boot/` |
| Middleware spec | A web request with no organisation sees no rows | `api/spec/middlewares/` |
| Web component tests | Fit/gap table and discovered skills card against rows shaped like the API's | `web/src/components/fitgap/*.test.tsx` |
| CI | API specs on Postgres and Redis; web tests, type check and build | `.github/workflows/ci.yml` |

Every defect spec has a **control** next to it: the same request made by the rightful owner, or the same row without the defect. If the control is red the set-up is wrong; if only the defect case is red the defect is real. That is how each red below was shown to fail for the stated reason.

## How to run it

Everything runs in CI. To run it locally:

```
# the gate's own tests, and the gate against a description
node --test scripts/check-ready.test.mjs
PR_BODY="Spec: assessment/specs/<name>.md" BASE_SHA=<base> HEAD_SHA=HEAD node scripts/check-ready.mjs

# web
cd web && npm ci && npm test && npm run build

# api (needs Ruby 3.3.2, PostgreSQL and Redis; see api/README.md)
cd api
export RAILS_ENV=test DB_HOST=... DB_USERNAME=... DB_PASSWORD=... DB_NAME=app_test \
       REDIS_URL=redis://localhost:6379/0 SECRET_KEY_BASE=any-test-value \
       ALLOWED_ORIGINS=http://localhost:5173 GEMINI_API_KEY=test-key TOKEN_EXPIRATION_TIME=3600
bundle exec rails db:prepare
bundle exec rspec
```

`ci.yml` shows the exact environment CI uses.

## How to extend it

1. Write a spec in `assessment/specs/` from `TEMPLATE.md` and link it in the pull request.
2. Add a test first and watch it fail for the right reason. Build the data with the helpers in `api/spec/support/world.rb` (`create_org`, `create_dataset`, `assessor_headers`). Add a control case.
3. Fix the defect, keep the test, and commit the failing test and the fix separately so the history shows red then green.
4. For a new model that holds tenant data, include the tenant concern and add an isolation case to `tenant_isolation_spec.rb`.

## Red to green

Every defect below was found by the net (or by reading, and then locked by a failing check), made red, and then fixed in a separate commit. No check was deleted or weakened to get green.

| Defect | Red | What was red and why | Green | What changed |
|---|---|---|---|---|
| AUD-14 production cannot load | fe12a56 | Production boot spec: `undefined method active_job` | 8246583 | Require the Active Job railtie |
| AUD-15 eager load fails | fe12a56 | `NameError` on `AudioWebsocketMiddleware`; first seen by CI, not by me | 82fffd8 | Map the file names to the `WebSocket` class names |
| AUD-03 fit/gap row shape | 5115f26 | "Required" column empty; override flag `nil` | 025b40c | Web reads `expected_level`; engine sends `is_override` |
| AUD-04 confidence | b7332cd | Model says high on one probe, stored as high | 280284e | Confidence derived from the coverage row |
| AUD-02 tenant isolation | b7332cd, 189ffa0 | Other organisation got 200 / 201 instead of 404; request with no organisation saw rows | 6ef0dac, 9f8cdc8 | Lookups go through the session's tenant; the tenant context is always set |
| AUD-01 login organisation | faceb7e | An admin of one organisation received a token for another | 4f1e452 | Organisation read from the user record; header ignored |
| AUD-04b unreadable level stored as L1; AUD-07 overrides lost on a repeated run | fa61f5a | Level `unknown` was accepted and stored as 1; a repeated run deleted the override; a failure midway left no skills | 84365ad | Levels parsed strictly; one transaction; skills updated in place so overrides survive |
| AUD-18 transcript turn lost on a failed save | 801ac3f | Save reported nothing on failure; the coverage analysis was queued for a turn that did not exist; the browser was not told | 8033b14 | Retry three times, then log, skip the analysis and send `transcript_save_failed` |
| AUD-06 skill promoted to covered without judgement | aafc3c1 | Promoted skill not flagged; portfolio reported high confidence for it | f498fd6 | Flag `auto_advanced`, cleared when the analyzer judges the skill; at most medium confidence while flagged |
| AUD-21 interview ended early by a closing phrase | f193cfd | A closing phrase before any closing signal scheduled the end as all covered | d1f6149 | A closing phrase is trusted only after the system asked the model to close |
| AUD-22 half-spoken sentence lost on close | 81de55d | Buffered text was dropped when the connection closed or the client was replaced | 4713b4f | Buffers are handed over first |
| AUD-19 two connections on one invite | 81de55d, d7211aa | The first socket was not told, and a grace timer ended a session whose candidate had come back | 4713b4f, a8a64ce | The newest connection replaces the older; the timer skips a session that has a live connection |
| AUD-08 discovered skills card | e0f0ce8 | Level printed as `2`; medium confidence called confirmed | 9dd2eb6 (PR #1) | Level label and honest confidence label |

The AUD-04b and AUD-07 rows were first rated P2 and re-rated P1 during the release review, after rereading the brief's rule that any data-integrity issue is at least P1. Red is `fa61f5a`, green is `84365ad`.

Two details worth saying out loud:

- The first CI run on the API was red before any of my defect specs ran: eager loading failed. That was a real defect the net caught by itself, and it hid every other spec until it was fixed.
- After fixing the production boot, the production boot spec failed again, this time because the app refuses to start without its model variables. That is a deliberate check, not a defect, so the spec now supplies them.

## What each check protects, and what it does not

| Protects | Does not cover |
|---|---|
| A change cannot merge without a linked spec, acceptance criteria and a test, and a test cannot be removed or skipped quietly | Whether the spec is any good; the gate checks it exists and has the sections |
| Cross-organisation reads, exports and overrides on portfolio data; login choosing the organisation; a web request without an organisation | Background jobs and the audio sockets, which run unscoped by design and have no tests |
| Confidence and the fit/gap row shape between the API and the web | Other fields of the API and the web, which are not under a shared contract |
| The app loads with eager loading and in production | A real production deployment, real model calls, real audio |
| The web renders the values the API sends | Real browser behaviour: no end-to-end or accessibility test was run |

## Limits to know

- **Owner override.** The repository owner can force a merge past the required checks (the rule has a bypass for the owner so that direct commits to `main`, which the brief allows, still work). The gate stops the default path and makes an override a visible, deliberate act; it does not stop the owner.
- **Gate scope.** It is a structural check. It cannot tell a meaningful test from an empty one.
- **Test environment.** The API specs run on a throwaway database with test values. Nothing here touches a real database or a real model.
- **Identifiers.** Names that identified the organisation that supplied the code were replaced with neutral names before this repository was first published. Behaviour is unchanged. This applies to comments, sample configuration and documentation only.
