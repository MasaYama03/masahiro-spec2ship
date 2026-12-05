# 01. Assessment of the platform

## In five minutes

The platform is a Rails API and a React web app that run an audio interview, build a skills portfolio from it, and compare that portfolio with a vacancy. It looks finished. It had no tests, no CI and no pull-request process, and the audit found three kinds of risk:

1. **It could not start in production.** The production environment file used a setting whose component was never loaded (AUD-14, P0), and two classes could not be autoloaded when eager loading is on, which is the production default (AUD-15, P1).
2. **Organisations are not isolated.** Login lets a client pick which organisation it signs in as (AUD-01), and most portfolio data was looked up by id alone (AUD-02). Another organisation's candidate data could be read, exported and overwritten. This is a data-integrity and confidentiality risk, so it is at least P1.
3. **The screens and the data disagree.** The fit/gap table showed an empty "Required" column and never marked human overrides (AUD-03), and stored confidence labels came from the language model's own claim instead of from the interview coverage (AUD-04). Both look fine on screen and are wrong underneath.

Behind all three is one cause: **nothing required a change to carry a spec, acceptance criteria or a test** (AUD-05). The quality net in `02-quality-system.md` addresses that cause. The release call is in `03-release-decision.md`.

**Ship line.** Every P0 and P1 item is fixed except one: AUD-06 (a skill can be marked covered without evidence). It is P1 by the brief's definitions and cannot be fixed without a product decision, so **this version is blocked**. AUD-18 (a transcript turn lost silently) was open at v1.0.0 and is fixed after it. Also open: P2 and P3 items, one stated limit on tenant isolation (background jobs and the audio sockets run unscoped by design), and an audio path that was only partly reviewed. The release decision is in `03-release-decision.md`.

## How to read the table

- **Severity** follows the brief: P0 the objective cannot be reached at all; P1 looks like it works but the data or logic is wrong underneath, or reachable only with a workaround, and any data-integrity issue is at least P1; P2 works and the data is correct but with a limited issue; P3 purely cosmetic. Applied top to bottom, stop at first match.
- **Type** separates a missing or ambiguous spec (`SPEC`, we never defined it) from a build that does not match what was defined (`BUILD`).
- **Evidence** says how each finding was found. Findings marked *reproduced* were turned into an automated check that failed for the stated reason before the fix. Findings marked *read from code* were not run.
- The list is ranked: severity first, then how much each one hides behind a working screen.

## Ranked findings

| ID | Sev | Type | Layer | Finding | Impact | Evidence | Status |
|---|---|---|---|---|---|---|---|
| AUD-14 | P0 | BUILD | api, config | `config/environments/production.rb` sets `config.active_job`, but the Active Job railtie is never required, so the production environment fails to load (`NoMethodError`). | The API cannot start in production: the main function is unavailable and there is no workaround without a code change. | *Reproduced.* `RAILS_ENV=production` fails at boot; check: `api/spec/boot/eager_load_spec.rb`. | Fixed (8246583) |
| AUD-01 | P1 | BUILD | api, auth | Login picks the organisation from a client-supplied `X-Tenant-Scheme` header (fallbacks: first organisation, then a hard-coded name). The users table has no organisation column. | Any admin can ask for a token for any organisation and act as it: read and change assessments, candidates and portfolios. | *Reproduced:* an admin of one organisation received a token for another. Check: `api/spec/requests/login_organisation_spec.rb`. | Fixed (4f1e452) |
| AUD-02 | P1 | BUILD | api, data | Tenant isolation is opt-in. Only three models include `TenantScoped`; portfolios, ratings, fit/gap reports, transcript turns and coverage rows are found by id alone, and the default scope fails open when no tenant is set. | With sequential ids, an assessor of one organisation could read, export and override another organisation's candidate portfolio. | *Reproduced* for portfolio, export, override and fit/gap (`api/spec/requests/tenant_isolation_spec.rb`) and for a request with no organisation (`api/spec/middlewares/tenant_resolver_middleware_spec.rb`). | Fixed for web requests (6ef0dac, 9f8cdc8). **Stated limit:** background jobs and the audio sockets still run unscoped by design |
| AUD-15 | P1 | BUILD | api | The WebSocket middleware classes are spelled `WebSocket` while their files say `websocket`, so the autoloader raises `NameError` when eager loading is on (CI, and production by default). | The app cannot be loaded with eager loading; hidden locally because the test environment does not eager load. | *Reproduced*, and first found by CI itself: `CI=true` eager load fails; check: `api/spec/boot/eager_load_spec.rb`. | Fixed (82fffd8) |
| AUD-03 | P1 | BUILD | seam | The fit/gap table reads `required_level` and `is_override`; the API sends `expected_level` and never an override flag. | The "Required" column is empty on every row and human overrides are never marked. The report looks normal but the assessor cannot verify any gap. | *Reproduced.* `web/src/components/fitgap/ComparisonTable.test.tsx`, `api/spec/services/fit_gap/engine_spec.rb`. | Fixed (025b40c) |
| AUD-04 | P1 | BUILD | api, data | The portfolio generator stores the model's own `confidence` and forces `level` with `to_i.clamp(1, 5)`, so an unreadable level becomes L1. The documented rule says confidence is computed from probe count and coverage state, but no code computes it. | A "high confidence" label that the interview evidence does not support, and a fake L1, enter the report and the fit/gap. | *Reproduced* for confidence: `api/spec/services/portfolios/generator_spec.rb`. | Fixed: confidence (280284e) and the level clamp (84365ad, see AUD-04b) |
| AUD-05 | P1 | SPEC | workflow | No acceptance criteria, definition of done or test anywhere; the specification is two narrative documents kept outside the repository, with nothing tying them to the code. No spec exists for tenancy, vacancies, fit/gap rules, override, export or transcript retention. | Nobody can say whether a feature is correct, and every change risks a silent regression. This is the root of AUD-01 to AUD-04. | Repository: 0 specs, 0 CI, 0 pull-request template. | Fixed by the gate and CI (see `02-quality-system.md`) |
| AUD-12 | P2 | BUILD | api, auth | `TenantResolverMiddleware` sets the tenant from a JWT claim without verifying the signature, or from a header or the Referer, before authentication. Public candidate routes run with an attacker-chosen tenant. | The tenant context can be forged on routes without a token; it amplifies AUD-01 and AUD-02. | *Read from code.* `tenant_resolver_middleware.rb`. | Open |
| AUD-04b | P1 | BUILD | api, data | An unreadable or missing level from the model was stored as L1 without an error. First rated P2 as a split-off of AUD-04, then re-rated P1: the brief says any data-integrity issue is at least P1. | A wrong level looks valid and flows into reports and the fit/gap. | *Reproduced.* `api/spec/services/portfolios/generator_spec.rb`. | Fixed (84365ad) |
| AUD-06 | P1 | BUILD | api | `advance_stale_partials` promotes any skill that is `partial` with four or more probes to `covered` without judging evidence; only skills updated in the same job are excluded. First rated P2 for its limited effect on session length, then re-rated P1: the logic is wrong underneath while the session looks normal, and a skill can be reported as covered that was never properly assessed. | A session can end as "all covered" with a skill that was never really assessed, and the report then rests on it. | *Read from code.* `coverage_analyzer_worker.rb`. Not reproduced. | **Open: blocks the release.** Not fixed because the rule for "covered" is ambiguous (AUD-09) and fixing it means guessing a product rule |
| AUD-07 | P1 | BUILD | api, data | `save_skills` ran `destroy_all` then `create!` without a transaction, and a rating's override was destroyed with it. A failure midway lost the old skills; a redelivered job after completion deleted human overrides. Reachable through job redelivery, not through the regenerate endpoint. First rated P2 because of that narrow route, then re-rated P1: silently losing a human decision is a data-integrity issue. | An assessor's override decisions can disappear silently. | *Reproduced.* `api/spec/services/portfolios/generator_spec.rb`. | Fixed (84365ad) |
| AUD-08 | P2 | BUILD | web | The "Discovered Skills" card printed the raw level (`2`, not `L2`), called every confidence except low "confirmed", ignored overrides, and typed the level as a string while the API sends an integer. | Ratings look more certain than they are; overrides are invisible on that card. | *Reproduced.* `web/src/components/fitgap/DiscoveredSkill.test.tsx`. | Level label, confidence label and type fixed (PR #1, 9dd2eb6). Override display on the card still open |
| AUD-09 | P2 | SPEC | spec | The two product documents contradict each other on discovered skills: the initial probe count is 1 in one and 0 in the other. One also contradicts itself: a 45-minute limit but timestamps at 0:51 and 1:08, and "all covered" at 38:00 before them. | No acceptance data can say which behaviour is right; code follows one document by guess. | Document comparison. | Open (needs a decision from the product owner) |
| AUD-10 | P2 | BUILD | api | On override, the fit/gap report is destroyed first and rebuilt in an asynchronous job. If the job fails the report is gone until the UI triggers it again. | The report disappears for a while and looks as if it never existed. | *Read from code.* `portfolio_skills_controller.rb`. | Open |
| AUD-11 | P2 | BUILD | config | A `VITE_DEV_TOKEN` falls back to a credential in the web bundle if set at build time; the token is kept in `localStorage`; the sample config allows any origin; the container runs as root; one HMAC secret is shared with another system. | A deployment mistake leaks an admin token; compromise of one system brings down the other. | *Read from code.* `authAtom.ts`, `application.yml.sample`, `Dockerfile`, `json_web_token.rb`. | Open |
| AUD-18 | P1 | BUILD | api, data | In the audio socket, saving a transcript turn swallows every error except a duplicate: a failed save is only logged and the turn is lost. The portfolio and the coverage are later built from the transcript. Rated P1 by the brief's rule that any data-integrity issue is at least P1, although it needs a database failure during an interview. | A turn can go missing without any sign; the portfolio then looks complete but rests on an incomplete interview. | *Read from code.* `audio_websocket_middleware.rb` `save_transcript_turn`. Not reproduced. | Fixed (801ac3f red, 8033b14 green). A save is retried three times; if it still fails the turn is logged with session and turn number, no coverage analysis is queued for it, and the browser gets `transcript_save_failed`. How the screen shows that message is not part of this change |
| AUD-19 | P2 | BUILD | api | Nothing stops two connections on the same invite token. Each takes its turn counter from the database at connect time, so concurrent connections can collide on the unique turn number, and the second turn is dropped silently by the duplicate rule above. Two model sessions would also run. | Two open tabs could duplicate cost and lose turns. | *Read from code.* Not reproduced. | Open |
| AUD-20 | P3 | BUILD | api | The invite token travels in the socket address query string, so it can appear in server and proxy logs. | A token in a log is a credential in a log. | *Read from code.* | Open |
| AUD-13 | P3 | BUILD | docs | READMEs disagree: the API README refers to a sibling folder that does not exist; the web README names a different API port than `.env.example` and the root README. | Confusing onboarding. | READMEs, `.env.example`. | Open |
| AUD-16 | P3 | BUILD | web | No `package-lock.json`, so installs resolve new versions every time. | A build can go red or green because a package changed, not the code. | Repository listing. | Fixed (f732be8) |
| AUD-17 | P3 | SPEC | docs | The root README says the product specification is in `/assessment/specs`; that folder did not exist in the original import and the documents are kept elsewhere. Whether this was intentional is unknown. | A reader is sent to an empty place. | Original import listing. | Fixed (896ccf6): the README now describes what the folder holds |

## Systemic patterns

1. **The contract is kept by prompt and convention, not by code.** The rules for confidence, probe counts and levels live in the text of a language-model prompt and the code accepts whatever comes back. This is why AUD-04 and AUD-06 exist, and why a model that over-claims goes straight into a report.
2. **Isolation is opt-in and fails open.** Every new model has to remember to include the tenant scope, and every controller has to remember not to use a bare `find`. AUD-01, AUD-02 and AUD-12 are the same mistake in three places.
3. **Two services, no shared contract.** The TypeScript types are written by hand and had drifted from the JSON the API sends (field names, level type). AUD-03 and AUD-08.
4. **Hidden by the environment.** The production boot failures (AUD-14, AUD-15) were invisible locally because the test environment does not eager load and nothing ever ran the production configuration. They surfaced only when CI ran with `CI=true`.
5. **No input before building.** Without acceptance criteria and tests, every class of bug above could pass unseen. AUD-05.

## Ship / do-not-ship line

**Do not ship** a version in which any of these is open. These are closed at the time of writing:
- AUD-01 (tenant from the user's own record) and AUD-02 (scope fails closed for web requests).
- AUD-14 and AUD-15 (production must start).
- AUD-03, AUD-04, AUD-04b and AUD-07 (screens and stored data agree with the API and the interview, and no human decision is lost), each with a check that keeps them closed.
- AUD-18 (a transcript turn that cannot be saved is retried, then surfaced).
- AUD-05 turned into a gate (linked spec, acceptance criteria, required test).

**Open and blocking at the time of writing:** AUD-06.

**Stated limit, not hidden:** background jobs and the audio sockets run without a tenant scope. Changing that touches the audio interview path, which has no tests; it is owned by the platform team and should be done together with tests for that path.

**May ship with a recorded risk and an owner:** AUD-08 to AUD-13 and AUD-19 to AUD-20.

## What I did not check

- The audio WebSocket path was reviewed in part. **Read and covered by tests:** who may open a connection (AUD-18 to AUD-20 came from this read). **Read, not tested:** the time ceiling timers, the end-session message. **Not read:** the Gemini Live client, reconnection and resumption logic, coverage injection, and `coverage_websocket_middleware.rb`. No real audio or model was used.
- Session lifecycle handlers, assessment and vacancy input validation, the system prompt compiler (prompt injection through assessor input), and PDF export.
- Foreign keys, constraints and indexes against query patterns, except where named above.
- Dependency audit (`bundle audit`, `npm audit` for known advisories): not run; only the lock file was added.
- No load, accessibility or browser-level test was run. Findings marked *read from code* were not reproduced by running the application.

## Notes on the repository itself

- The original repository contains no notes, tickets or release notes in its head or history (two commits). Specification lives outside the repository.
- No real API key, token or password was found in the code (patterns for common key and token formats returned nothing); only placeholders in `application.yml.sample` and `.env.example`.
- Identifiers that name the organisation that supplied the code appeared in comments and configuration files. They were replaced with neutral names before the first publication of this repository; see the neutral note in `02-quality-system.md`.
