# Dogfight — Test Plan

## 1. Strategy
Quality comes from **testing the money math exhaustively and everything else proportionally**. Tests are written *before* the code (TDD) and are the main guardrail on Copilot-generated code. A PR without tests for its acceptance criteria is not reviewed.

```
          ▲  Manual exploratory + UAT pilot (1 real game)
         ▲▲  E2E: Playwright on iPhone, iPad and desktop viewports + axe (≈ 25 critical journeys)
       ▲▲▲▲  API integration: WebApplicationFactory + Testcontainers SQL Server (every endpoint × role)
   ▲▲▲▲▲▲▲▲  Unit: Domain rules (100%), validators, React components and hooks
```

## 2. Test levels

| Level | Tools | Scope | Gate |
|---|---|---|---|
| Domain unit | xUnit v3, Shouldly | BR-01…BR-14 | **100% line and branch** on `Dogfight.Domain` |
| Golden vectors | xUnit theory loading `docs/reference/golden_vectors.json` | Every vector must match exactly | 100% pass |
| Property-based | FsCheck | Invariants (see §4) | 100% pass, 1,000 cases each |
| Mutation | Stryker.NET (Domain only) | Proves the tests actually catch bugs | Mutation score ≥ 90% |
| Application/API integration | WebApplicationFactory, Testcontainers (SQL Server 2022), Respawn | Endpoints, EF mappings, migrations, concurrency, authorization | Back end ≥ 85% lines |
| Authorization matrix | Generated xUnit theory | Every endpoint × {anonymous, player, other player, admin} → expected status | 100% of endpoints covered (test fails if a new endpoint is missing) |
| Contract | OpenAPI snapshot + generated TS client compile | No unreviewed API changes; email never in non-admin schemas | Snapshot reviewed in PR |
| Front-end unit/component | Vitest, Testing Library, MSW (mock API) | Components, hooks, offline queue, theme | ≥ 80% lines |
| End-to-end | Playwright (Chromium, WebKit) with projects: iPhone 15, iPad Pro 11, Desktop 1440 | Critical journeys (§3) | All pass on PR (smoke) and nightly (full) |
| Accessibility | @axe-core/playwright, manual VoiceOver/TalkBack and keyboard pass | WCAG 2.2 AA | 0 serious or critical issues |
| Visual regression | Playwright screenshots (light and dark) | Key screens | Reviewed diffs |
| Performance | Lighthouse CI (PWA, performance ≥ 90), k6 load test | NFR-04/05 | Thresholds met |
| Security | CodeQL, dependency review, secret scanning, OWASP ZAP baseline (nightly against test) | See SECURITY_PLAN | No high or critical findings |
| Offline/resilience | Playwright offline mode, throttled 3G profile | BR-13 | All pass |
| Backup/restore | Scripted point-in-time restore drill | NFR-06 | Quarterly |
| UAT | Pilot game in parallel with paper cards | Whole system | Results match 100% |

## 3. Critical end-to-end journeys (minimum set)
1. Admin signs in (MFA) → adds 4 players → edits one → deactivates one.
2. Admin creates a game → selects 20 players → auto-generates 5 foursomes → drags a player between groups (mouse **and** keyboard) → overrides a CH → finalizes → email outbox has 20 messages.
3. Finalize is blocked when a player has no tee, and shows the reason.
4. Player signs in on iPhone → sees tee time, group and quota → enters 18 holes → posts → card becomes read-only.
5. Player goes offline on hole 4 → enters holes 4–9 → reconnects → all sync once, with no duplicates.
6. Two players claim the same Blue Plate → the later claim leads → admin confirms the winner.
7. Leaderboard updates within 30 seconds of a score save. Ties show "T".
8. Admin marks buy-ins → payout breakdown matches the golden vector for the same inputs → closes the game → standings update.
9. Player tries an admin URL or API → 403. Player tries to edit another player's card → 403.
10. Light/dark toggle persists. No axe violations on every page in both themes.
11. Admin reopens a closed game with a reason → audit entry exists.
12. Draft edited by two admins → second save gets a conflict message (no silent overwrite).
13. Admin selects Front for odd quota 15 → 8/7; Finalize snapshots the choice; changing the default later leaves the game unchanged.
14. Admin enters paper cards after play, corrects a posted card and overrides a plate; authorization, reason and before/after audit are verified; closed results require reopen.
15. Select winners by actual net, then reverse-hole gross strokes (individual) or gross sums (pairs), including front-nine prizes; identical cards block settlement.
16. A known winner leaves without collecting → award stays unpaid across weeks; admin marks disbursed after close → audit recorded, buy-in/pot/standings unchanged; repeated requests never duplicate payment records.
17. An unpaid pair member or blind donor makes that pair ineligible; marking buy-in paid recomputes provisional eligibility; missing eligible winners block close.

## 4. Property-based invariants (FsCheck)
- Hole points ∈ {0, 1, 2, 4, 8, 16, 32}, and they're never negative.
- `front + back == total` for every quota, and |front − back| ≤ 1.
- Foursome generator: every selected player is placed exactly once and group sizes are within the allowed range.
- Pair draw: every player appears exactly once (plus at most one blind draw).
- Payouts: sum of all named awards == pot, including plate awards, individual residuals and blind-half transfers. Every monetary input/output is an integer dollar; no residual is left unallocated. Uncollected awards still count as allocated liabilities.
- Leaderboard order is a stable sort by pace (descending), with ties sharing a position.

## 5. Golden vectors (single source of truth)
`docs/reference/dogfight_rules.py` is the executable specification. Run `python docs/reference/dogfight_rules.py` to regenerate `golden_vectors.json`. Changing a rule requires, in one PR: PRD update, reference update, regenerated vectors, an ADR, and green C# tests.

Sample vectors (from the file):

| Case | Input | Expected |
|---|---|---|
| Worked example (ICC layout) | Quota 20 (10/10); front 5 pars, 1 bogey, 3 doubles; back 3 pars, 1 birdie, 4 bogeys, 1 double | Front 11 pts (+1), back 14 pts (+4), total **+5** |
| Course handicap | HI 10.4, slope 131, CR 71.2, par 72 | CH **11** |
| Course handicap (plus) | HI −2.1, slope 135, CR 72.8, par 72 | CH **−2** |
| ICC course handicap | HI 11.6 on White, Men 71.6/129, par 71 | CH **14**, quota **22 (11/11)** |
| ICC course handicap (Ladies) | HI 11.6 on Gold, Ladies 74.6/131, par 71 | CH **17**, quota **19 (9/10)** |
| ICC course data | `icc_course.json` | `validate_course` passes; 9 tees reconcile to the printed Out/In/Total |
| Quota (odd) | CH 21 | 15 = **7 front / 8 back** |
| Quota (floor) | CH 40 | **0** (warning) |
| Payout | 20 paid × $20, 8 plates × $12 | Pot $400; remainder $304; four $76 shares; individual $76; each of six pair-member awards $38 |
| Payout | 24 paid, 8 plates | Four $96 shares; individual $96; pair-member awards $48 |
| Payout | 17 paid, 8 plates | Remainder $244; share $61; six $30 pair-member awards; residual $3 goes to individual, who gets $64 |
| Payout blocked | 20 paid, 6 confirmed of 8 configured plates | Close blocked; no no-winner money redistributed |
| Blind payout | 20 paid, blind pair wins front and whole round | Two $38 blind halves redirected; individual receives $152; all awards plus $96 plates equal $400 |

Reference acceptance checks (no Sprint 0 tooling required):
`python -B -m unittest discover -s docs/reference -p test_dogfight_rules.py`.
Vectors now also contain `payout_errors` (blocked settlements) and `prize_winners`
(net ranking, paid eligibility, individual/pair reverse-hole ties).
Monetary vector fields changed from decimal strings to integer dollars;
`third`/`overall_each` are replaced by `quarter`/`overall_award`, with a new
whole-round pair award and allocated residuals. The old tied-winner split
vector is replaced by explicit winner-resolution/error vectors.

## 5a. Course data tests (BR-15)
- **Seed parity:** load `icc_course.json` and compare it field by field with the seeded database (no hand-typed numbers in tests).
- **Invariants:** port `validate_course` to xUnit; also run it in CI against the JSON on every PR that touches `docs/reference/`.
- **Tee eligibility:** Ladies rating set + Blue or Blue/White → validation error.
- **Visual:** Playwright screenshot of the full-card view against mockup `08-scorecard-full-light.png` (layout, not pixels).

## 6. Test data
- **Synthetic only.** No real member names or emails in fixtures, seeds, screenshots or logs (use `@example.com`).
- Builders such as `PlayerBuilder` and `GameBuilder` keep tests readable. A seeded "demo game" supports E2E and UAT in the test environment.

## 7. Entry and exit criteria
- **Story done:** acceptance criteria automated, all gates green, PR reviewed (Copilot review + human).
- **Release candidate:** all M stories done; full E2E + accessibility + ZAP + load test green; restore drill passed; no open high or critical defects.
- **Go-live:** a UAT pilot game reconciles 100% with paper results and the product owner signs off.

## 8. Defect management
Severity: **S1** wrong money or score / data loss / security → fix before anything else, with a regression test required. **S2** blocks a journey. **S3** workaround exists. **S4** cosmetic. Every bug fix PR starts with a failing test that reproduces it.
