# Dogfight — Product Backlog (Epics → Features → User Stories → Tasks)

> **How Copilot should use this file**
> 1. Work on **one story at a time**, in the order of [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md).
> 2. Each story becomes one GitHub Issue, one branch (`feat/<story-id>-short-name`) and one PR.
> 3. Start with the acceptance criteria. Write **failing tests first** (each `Given/When/Then` becomes at least one test), then implement and refactor.
> 4. A story is done only when it meets the **Definition of Done** in [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md#definition-of-done).
> 5. Cite business rules (`BR-xx`) and story IDs in test names and the PR description.

**Priority:** M = Must (Release 1), S = Should (Release 1 if time allows), C = Could (Release 2+).
**Size:** S ≤ ½ day • M ≤ 2 days • L ≤ 4 days (split anything larger).

---

## Epic E0: Foundation & developer experience

### F0.1 Repository and environment
**US-0.1 Dev environment** (M, M)
*As the developer, I want a one-command dev environment so that Copilot's coding agent and I build and test identically.*
- **Status (2026-12-09):** implementation and container acceptance verified: setup, build/rebuild, all tests, lint/types, SQL readiness, Git access and app startup pass. Approved package proxies stay in ignored local configuration. Ready for review, not closed or merged; human review and GitHub setup-workflow execution remain pending. See [README verification status](../README.md#verification-status-2026-12-09).
- **Given** a fresh clone **when** I open it in VS Code **then** the dev container starts with the .NET 10 SDK, Node 22 LTS, the SQL Server container, the Azure CLI, `azd` and `gh`.
- **Given** the container **when** I run `make test` (or `./build.ps1 test`) **then** all back-end and front-end tests run.
- Tasks: [x] `.devcontainer/devcontainer.json` + `docker-compose.yml` (SQL Server 2022) [x] solution and projects per [ARCHITECTURE.md §3](ARCHITECTURE.md#3-repository-layout-monorepo) [x] `Directory.Build.props` (nullable, warnings as errors, analyzers) [x] `.editorconfig` [x] Vite + React + TypeScript strict app in `src/web` [x] ESLint + Prettier [x] `Makefile` targets: setup, build, test, lint, e2e, run [x] repository-root `.github/workflows/copilot-setup-steps.yml` so the cloud coding agent can build and test (commands run in `dogfight`)

**US-0.2 CI pipeline** (M, M)
*As the product owner, I want every PR automatically built, tested and scanned so that broken or insecure code cannot merge.*
- **Status (2026-12-10):** automation implemented in [PR #4](https://github.com/cbutler105/VibeCoding/pull/4). The repository is now public, and `main` branch protection requires up-to-date `build-test-lint`, `dependency-review`, `analyze (csharp)` and `analyze (javascript-typescript)` checks, one approving review and resolved conversations, including for admins. CodeQL and dependency review run without availability skips; workflow errors fail their checks.
- **Given** a PR **when** checks run **then** the pipeline does: build → unit tests → integration tests (Testcontainers) → front-end tests → lint/type check → coverage gate (back end ≥ 85%, Domain = 100%, front end ≥ 80%) → CodeQL (C# and JS/TS) → dependency review → Playwright smoke tests.
- **Given** any failing check **then** merge is blocked by branch protection.
- Tasks: [x] `.github/workflows/ci.yml` [x] `codeql.yml` [x] `dependency-review.yml` [x] `dependabot.yml` (nuget, npm, github-actions, weekly) [x] branch protection + required checks [x] pin Actions to commit SHAs [x] upload coverage reports and the Playwright trace as artifacts

**US-0.3 Infrastructure as code and deployment** (M, L)
*As the product owner, I want environments created from code so that dev, test and prod are identical and reproducible.*
- **Status:** offline implementation validated in draft PR #6 (story #5), stacked on US-0.2 (#4), which still requires human approval/merge. Build/tests/lint, infrastructure checks, CodeQL and dependency review pass. No cloud provisioning/deployment or cost approval. See [deployment runbook](DEPLOYMENT.md). Live acceptance and human review remain required; the story is not closed.
- **Given** `azd up` **then** the following are created: Static Web App, Container Apps environment + app, Azure SQL serverless, Key Vault, ACS Email, App Insights and a user-assigned managed identity.
- **Given** a merge to `main` **then** the app deploys to *test* automatically, and to *prod* after manual approval (GitHub Environment protection).
- Tasks: [ ] `infra/main.bicep` + modules [ ] `azure.yaml` [ ] GitHub OIDC federated credential [ ] `deploy.yml` with environments [ ] EF migrations as a deployment step (idempotent script, reviewed) [ ] smoke test after deploy

### F0.2 Identity skeleton
**US-0.4 Sign in and roles** (M, M)
*As a user, I want to sign in with my email (no password) so that I can see my game, and admins get admin features.*
- **Given** an unauthenticated user **when** they open an admin route **then** they are redirected to sign in.
- **Given** a Player token **when** it calls any `/api/admin/*`-class endpoint **then** the response is `403`.
- **Given** an Admin **then** MFA or passkey is required by policy.
- Tasks: [ ] Entra External ID tenant + app registrations (SPA, API) [ ] MSAL.js in the web app [ ] JWT bearer auth + policies `AdminOnly`, `PlayerOrAdmin` [ ] map the signed-in email to a `Player` record [ ] tests for every policy on every endpoint (authorization matrix test)

### F0.3 Design system
**US-0.5 Theme and app shell** (M, M)
*As a user, I want a clean, consistent look in light and dark mode so that the app is easy to read on the course and indoors.*
- **Given** the OS is in dark mode **when** the app loads **then** dark theme is used. **Given** the user toggles the theme **then** the choice persists.
- **Given** any page **then** axe reports zero serious or critical violations in both themes.
- Tasks: [ ] tokens per [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md) in Tailwind config / CSS variables [ ] shadcn/ui base components [ ] responsive shell: top nav (desktop) and bottom tab bar (mobile) [ ] tee-color chip component [ ] `+/−/E` signed-number component [ ] PWA manifest, icons, service worker

---

## Epic E1: Rules engine (`Dogfight.Domain`): **build this first**

**US-1.1 Hole points** (M, S) · BR-01
- **Given** par 4 and strokes 4 **then** 2 points. **Given** strokes 1 on any par **then** 32. **Given** strokes ≥ par + 2 **then** 0. **Given** strokes < 1 or > 15 **then** a domain error.
- Tasks: [ ] `HolePoints.Calculate(int strokes, int par)` [ ] tests from `golden_vectors.json:hole_points` [ ] property test: points are never negative and are monotonically non-increasing as strokes rise (except hole in one)

**US-1.2 Course handicap** (M, S) · BR-02
- **Given** HI 10.4, slope 131, CR 71.2, par 72 **then** CH 11. **Given** HI 11.6 on ICC White (Men 71.6/129, par 71) **then** CH 14 and quota 22 (11/11). **Given** each golden vector **then** the result matches exactly.
- Tasks: [ ] `CourseHandicap.Calculate(decimal index, int slope, decimal rating, int par)` using `decimal` and `MidpointRounding.AwayFromZero` [ ] golden-vector tests including plus handicaps

**US-1.3 Quota** (M, S) · BR-03
- **Given** CH 21 **then** quota 15 = front 7 / back 8. **Given** CH 40 **then** quota 0 and a warning flag. **Given** CH −3 **then** quota 39.
- **Given** quota 15 and the admin chooses Front **then** 8/7; Back (default) yields 7/8. Finalize snapshots the choice and quotas.
- Tasks: [ ] `Quota.From(int courseHandicap, QuotaSettings settings)` [ ] odd-split setting [ ] golden vectors

**US-1.4 Round result and pace** (M, S) · BR-04, BR-05
- **Given** the `brief-worked-example-icc` vector **then** front +1, back +4, total +5.
- **Given** 13 holes played, 21 points and quota 24 **then** pace = 21 − 24 × 13/18 = +3.7 (one decimal).
- Tasks: [ ] `RoundResult.Calculate(...)` [ ] `Pace.Calculate(...)` [ ] partial-round handling (nulls = not played)

**US-1.5 Foursome generator** (M, M) · BR-10
- **Given** 20 players **then** 5 groups of 4 ordered by tee then HI. **Given** 18 players **then** groups 4/4/4/3/3. **Given** 17 players **then** 4/4/3/3/3. **Given** 5 players **then** 3/2 (the only case allowing a 2). **Given** 97 players **then** an error (max 96). **Given** a start of 5:55 PM with 3 groups at 10 minutes **then** an error (past 6:00 PM).
- Tasks: [ ] `FoursomeGenerator.Generate(players, startTime, interval)` (deterministic) [ ] property tests: every player is placed exactly once and group sizes are 3–4

**US-1.6 Random pairs** (M, S) · BR-08
- **Given** 20 players **then** 10 pairs, each player exactly once. **Given** 19 players **then** 9 pairs + 1 blind-draw pair (flagged). **Given** the same seed **then** the same pairs (reproducible audit).
- **Given** a blind pair wins front, back or whole-round **then** the real member gets their half and the blind half goes to the individual overall winner. The donor is another paid eligible player; both cards are used for net and gross-sum tie-breaks.
- Tasks: [ ] `PairDrawer.Draw(players, IRandomSource)` [ ] crypto-random production source and seeded test source

**US-1.7 Payout engine** (M, M) · BR-07, BR-09
- **Given** every `payouts` vector **then** each amount matches in integer dollars. **Given** $400 pot and $96 plates **then** four $76 shares and $38 per pair member. **Given** $340 pot and $96 plates **then** individual $64 and six pair-member awards of $30.
- **Given** plate total > pot, a configured plate without a confirmed eligible winner, or no eligible category winner **then** settlement is blocked. **Given** unpaid players **then** exclude them from pot and prizes; both pair members and blind donors must be paid.
- **Given** tied category net **then** compare individual gross strokes / pair gross sums on 18 back through 1; still identical blocks for audited admin resolution, never an automatic split.
- Tasks: [ ] `PayoutCalculator.Calculate(PayoutInput) → PayoutResult` [ ] checked integer-dollar money only [ ] eligible winner selection for individual, front/back/whole-round pairs [ ] property test: all named awards sum exactly to pot, including residual and blind transfers [ ] load `payout_errors` and `prize_winners` vectors

**US-1.8 Game state machine** (M, S) · BR-11
- **Given** a Draft game **when** Start is requested **then** an error (must finalize first). **Given** a Closed game **when** a score edit is attempted **then** an error. **Given** Reopen without a reason **then** an error.
- Tasks: [ ] `Game` aggregate with explicit transitions [ ] a test for every allowed and every disallowed transition (table-driven)

**US-1.9 Blue Plate rules** (M, S) · BR-06
- **Given** player A claims hole 3 at 9:10 and player B claims at 9:40 **then** B is the leader and A's claim is in history. **Given** a GIR-required plate and no GIR attestation **then** the claim is rejected. **Given** a claim on an unscored hole **then** it is rejected.
- Tasks: [ ] `BluePlate.Claim(...)` [ ] `BluePlate.ConfirmWinner(...)` (admin)

---

## Epic E2: Course & game configuration

**US-2.1 Seed ICC course** (M, S) · FR-C1, BR-15
- **Given** a new database **then** ICC exists with 18 holes (par 36/35/71) and 9 tees in card order (Blue, Blue/White, White, White/Gold, Gold, Gold/Silver, Silver, Silver/Green, Green); the 5 single tees are active and the 4 combo tees inactive.
- **Given** the seeded course **then** every value equals `docs/reference/icc_course.json` (test loads the JSON and compares) **and** `validate_course` invariants pass (per-tee Out/In/Total, stroke-index permutations, combo parentage).
- **Given** a Ladies player **when** the admin assigns Blue or Blue/White **then** a validation error (no Ladies rating).
- Tasks: [ ] `IccCourseSeeder` reads `icc_course.json` (embedded resource; no hand-typed numbers) [ ] `TeeRating` table (M/F) [ ] validators for BR-15 [ ] golden-vector test over `icc_course_handicap` (112 vectors)

**US-2.2 Edit course, tees and holes** (M, M) · FR-C1
- Tasks: [ ] admin API + validators [ ] Course & Awards page (mockup 04) [ ] edits don't change finalized games (snapshot test)

**US-2.3 Blue Plate templates** (M, S) · FR-C2, BR-06
- Tasks: [ ] CRUD template per course [ ] defaults for the 8 ICC plates [ ] copied into each new game

**US-2.4 Game settings** (M, S) · FR-C3
- Tasks: [ ] buy-in, quota base, odd-quota rule and tie rule per game, with defaults from settings

**US-2.5 ICC brand and theme** (M, S) · DESIGN_SYSTEM
*As a member, I want the app to look like our club's scorecard so that it feels official and familiar.*
- **Given** any page **then** the app bar shows the white ICC monogram and "Dogfight · Inverness Country Club" on ICC navy, in light and dark mode.
- **Given** the PWA is installed **then** the home-screen icon, splash and theme color use the ICC assets (`assets/brand/`).
- **Given** axe checks **then** no contrast violations in either theme.
- Tasks: [ ] copy `assets/brand/*` to `src/web/public/brand/` [ ] add `tokens.css` and fonts (Inter, EB Garamond via Fontsource) [ ] `<ClubMark>` and `<TeeChip>` (split chip for combo tees) components [ ] PWA manifest + favicon [ ] Playwright visual snapshots for app bar and scorecard in both themes

## Epic E3: Player roster

**US-3.1 Manage roster** (M, M) · FR-P1..P4
*As an admin, I want to add, edit and deactivate players so that I can build each week's field quickly.*
- **Given** valid data **when** saved **then** the player appears in the roster. **Given** a duplicate email **then** a validation error. **Given** HI "11.65" **then** it's rejected (one decimal place).
- **Given** a Player (not admin) **when** they call `GET /api/players` **then** `403`. **Given** any non-admin response containing a player **then** it has no `email` field (contract test).
- Tasks: [ ] entity + configuration + migration [ ] endpoints + FluentValidation [ ] Players page (mockup 02) with search, tee filter and edit drawer [ ] soft delete [ ] audit events

**US-3.2 CSV import** (S, S)
- Tasks: [ ] upload CSV (first, last, email, ghin, index, tee) → preview → validate → confirm

## Epic E4: Game setup & foursomes

**US-4.1 Create game and select field** (M, M) · FR-G1, FR-G2
- **Given** a date and course **then** a Draft game with Blue Plates copied from the template. **Given** a player selected **then** the week tee defaults to the preferred tee and CH and quota are calculated (US-1.2, US-1.3).

**US-4.2 Auto-generate foursomes** (M, M) · FR-G3, BR-10
- **Given** 20 selected players **when** I click Auto-generate **then** 5 groups with tee times from the start time.

**US-4.3 Drag and drop and overrides** (M, L) · FR-G3
- **Given** a player is dragged from Group 4 to Group 3 (which has 3 players) **then** both groups update and save. **Given** a group already has 4 **then** the drop is refused with a message.
- **Given** keyboard-only use **then** a player can be moved between groups (accessibility).
- **Given** an admin overrides CH **then** the quota recalculates (unless the quota is also overridden) and an "overridden" badge shows.
- Tasks: [ ] dnd-kit with keyboard sensor [ ] optimistic concurrency (`If-Match`) and conflict message [ ] autosave

**US-4.4 Finalize game** (M, M) · FR-G5, BR-11, BR-12
- **Given** all validations pass **when** I finalize **then** status = Finalized, quotas are snapshotted, one email per player is queued, and groups are read-only to players.
- **Given** a player without a tee **then** finalize is blocked with a clear list of problems.
- **Given** 2 unpaid players **then** a warning (not a block).

## Epic E5: Scoring

**US-5.1 Hole-by-hole entry** (M, L) · FR-S1..S3, BR-13
*As a player, I want to enter my score on each hole with one thumb so that keeping score doesn't slow down play.*
- **Given** hole 7 (par 4) **when** I set 5 **then** I immediately see "Bogey • 1 pt" and the totals update.
- **Given** I'm not in this game **when** I call the score endpoint **then** `403`. **Given** my card is posted **when** I edit **then** `409`.
- Tasks: [ ] scorecard endpoints (idempotent PUT) [ ] hole view UI (mockup 05, left) [ ] steppers with 44 px targets [ ] haptic feedback where supported

**US-5.2 Full scorecard view and paper entry** (M, M) · FR-S1, FR-S8
- Tasks: [ ] grid view (mockup 05, right) with birdie circles and double-bogey squares [ ] fast 18-score keypad entry

**US-5.3 Offline scoring and sync** (M, L) · FR-S7, NFR-03
- **Given** airplane mode **when** I enter holes 3–9 **then** they're saved locally with status "Pending". **Given** the connection returns **then** they sync in order with no duplicates (idempotency keys).
- **Given** the admin changed hole 5 meanwhile **then** I see a conflict banner and the server value is kept.
- Tasks: [ ] Dexie store + sync queue [ ] Workbox background sync [ ] Playwright offline test

**US-5.4 Post round** (M, S) · FR-S6
- **Given** 18 holes entered **when** I post **then** the card is locked and the leaderboard shows a final result. **Given** 17 holes **then** Post is disabled with the reason.

**US-5.5 Admin score correction** (M, S)
- **Given** a foursome used paper **then** admin enters complete cards after the round, including during Scoring Closed. **Given** a posted card **then** admin corrects it with a reason and before/after audit. Closed-result changes require reopen.
- Tasks: [ ] admin-only entry/correction endpoint + UI [ ] recompute affected results before close [ ] authorization and audit tests

## Epic E6: Blue Plates
**US-6.1 Claim a plate** (M, M) · FR-S5, BR-06 — UI on eligible holes, GIR prompt, "you are the current leader" state.
**US-6.2 Leaders panel** (M, S) · FR-L3
**US-6.3 Admin confirm or override** (M, S) · BR-06c — all plates, including longest putt; changes audited and closed-result changes require reopen; missing eligible winner blocks close.

## Epic E7: Random pairs
**US-7.1 Draw pairs** (M, S) · FR-G4, BR-08 — admin-only; redraw allowed until the first tee time; audit seed hash.
**US-7.2 Pairs on leaderboard and home** (M, S) · FR-L4, FR-H2

## Epic E8: Leaderboard
**US-8.1 Live leaderboard** (M, M) · FR-L1, BR-05
- **Given** a new score saved **then** all viewers see it within 30 seconds. **Given** no changes **then** the poll returns `304`.
- **Given** two players with the same pace **then** both show "T{n}".
- Tasks: [ ] leaderboard query (a single efficient SQL query, checked with the query plan) [ ] ETag [ ] UI (mockup 06) [ ] "updated Ns ago"

**US-8.2 Pot and estimated winnings** (M, S) · FR-L2, FR-L5
**US-8.3 Clubhouse TV mode** (S, S) · FR-L6 — read-only link, large type, auto-scroll.

## Epic E9: Payments, payouts and close
**US-9.1 Buy-in tracker** (M, S) · FR-$1
**US-9.2 Payout breakdown** (M, M) · FR-$2, FR-$3, BR-07 — four categories (individual overall, pair front/back/whole round), integer dollars, residual/blind transfers, line-by-line server calculation matching vectors.
**US-9.3 Close scoring and close game** (M, M) · FR-$4, BR-11 — blocks for unresolved ties, missing eligible winners, unconfirmed plates or insufficient pot; stores `PayoutResult`, paid-buy-in snapshot and named awards.
**US-9.4 Export results CSV** (S, S) · FR-$5
**US-9.5 Unpaid winnings and disbursement** (M, M) · BR-07, Q-05
- **Given** an award not collected **then** it stays on the cross-game unpaid-winnings list, never a later pot. **Given** an admin marks paid after close **then** actor/time and audit are recorded without changing the award, results or buy-in flag.
- Tasks: [ ] `WinningsAward` persistence [ ] admin list and mark-paid UI/API [ ] authorization, concurrency, audit, duplicate-request and closed-game disbursement tests [ ] reconcile already-disbursed awards before closing revised results

## Epic E10: Home, history and standings
**US-10.1 Home page** (M, M) · FR-H1..H4 (mockup 01)
**US-10.2 Game history and results detail** (M, S)
**US-10.3 Season standings** (M, S) · BR-14

## Epic E11: Notifications
**US-11.1 Group email on finalize** (M, M) · BR-12 — outbox, retry with backoff, per-player status, plain-text + HTML template, unsubscribe footer.
**US-11.2 Results email on close** (S, S)

## Epic E12: Security, audit, operations and go-live
**US-12.1 Audit log** (M, M) · NFR-10 — middleware / EF interceptor writing `AuditEvent`; admin audit viewer filtered by game.
**US-12.2 Security hardening** (M, M) — all tasks in [SECURITY_PLAN.md §5](SECURITY_PLAN.md#5-security-tasks-backlog).
**US-12.3 Observability** (M, S) — OpenTelemetry, dashboards, alerts (5xx rate, p95 latency, email failures, DB auto-pause wake time).
**US-12.4 Performance and load test** (M, S) — k6 script: 120 virtual users for 30 minutes on a production-like environment; NFR-04 thresholds.
**US-12.5 Backup and restore drill** (M, S) — restore point-in-time to a new database and verify the row counts.
**US-12.6 User acceptance test (UAT) and pilot** (M, M) — run one real Saturday game in parallel with paper; compare results 100%.

---

## Phase 2 (C = Could)
- **US-P2.1** GHIN player and handicap import (requires USGA API agreement) behind `IGhinClient`
- **US-P2.2** GHIN course import
- **US-P2.3** Additional game types (strategy pattern: `IGameFormat` for Umbrella, Calcutta, Wolf, Skins)
- **US-P2.4** Group scorer mode (one phone per foursome)
- **US-P2.5** Push notifications (Web Push) for "you've been passed on a Blue Plate"
- **US-P2.6** Multi-club / multi-course
- **US-P2.7** Player stats (scoring average, points trend, plates won)
