# Engineering Standards (applies to every Copilot agent in this repo)
These rules are non-negotiable. Every agent, every task, every pull request.

# Copilot instructions: Dogfight (ICC weekly quota-game app)

## What this repo is
A mobile-first PWA and .NET API that runs the Inverness Country Club weekly "Dogfight" quota game: roster, foursomes, quotas, live scoring, Blue Plates, random pairs, payouts. Requirements: `docs/PRD.md`. Backlog: `docs/BACKLOG.md`. Architecture: `docs/ARCHITECTURE.md`. Course data: `docs/reference/icc_course.json` (ICC scorecard rev. 4/26; readable view in `docs/reference/ICC_SCORECARD.md`). Brand and tokens: `assets/brand/` and `docs/DESIGN_SYSTEM.md`.

## Stack
- Back end: .NET 10, ASP.NET Core Minimal APIs, EF Core 10, Azure SQL, FluentValidation, xUnit v3 + Shouldly + FsCheck, Testcontainers.
- Front end (`src/web`): React 19, TypeScript (strict), Vite, Tailwind + shadcn/ui, TanStack Query, React Hook Form + Zod, dnd-kit, Dexie (IndexedDB), Vitest + Testing Library + MSW, Playwright.
- Infrastructure: Bicep + azd, GitHub Actions (OIDC).

## Workflow: strict Test-Driven Development
1. **Red** – Tests are written first, from the story's acceptance criteria, and must fail for the right reason.
2. **Green** – Write the minimum production code to make the failing tests pass.
3. **Refactor** – Improve design while all tests stay green.
- The agent that writes tests does not write production code, and the agent that writes production code does not change tests.
- No production code is merged without a test that proves each acceptance criterion.

## Definition of Done
- [ ] Every acceptance criterion is mapped to at least one passing test (listed in the PR description).
- [ ] Full test suite passes locally and in CI.
- [ ] Coverage on changed code meets the threshold; overall coverage does not drop.
- [ ] Lint and format checks are clean; no new warnings.
- [ ] No secrets, credentials or personal data in code, tests, fixtures or logs.
- [ ] Public interfaces and non-obvious decisions are documented.
- [ ] Code Reviewer and Security Reviewer agents have commented; all blocking findings resolved.
- [ ] A human has approved the PR.

See `docs/DEVELOPMENT_PLAN.md#definition-of-done`. In short: tests first and green, gates green, authorization matrix updated, axe clean in light and dark themes, docs/ADR updated.

## Code quality
- Follow SOLID, small functions, clear names, no dead code, no commented-out code.
- Prefer composition and dependency injection so code is testable.
- Handle errors explicitly; never swallow exceptions silently.
- No new dependencies without stating why in the PR (license, maintenance, security).

## Testing standards
- Test pyramid: many fast unit tests, fewer integration tests, few end-to-end tests.
- Tests are deterministic: no reliance on wall-clock time, randomness, network or test order (inject clocks, seed randomness, mock external services).
- Name tests by behavior: `should_<expected>_when_<condition>`.
- Arrange / Act / Assert structure; one behavior per test.
- Cover happy path, edge cases, invalid input and error paths.
- Never skip, disable or weaken a test to make a build pass.

## Branches, commits and PRs
- Branch: `<type>/<issue-number>-<short-description>` (types: feat, fix, test, refactor, docs, chore, ci).
- Commits: Conventional Commits, referencing the issue (`feat(auth): add token refresh (#123)`).
- One story per PR. Keep PRs small (target < 400 changed lines).
- PR description: summary, linked issue, acceptance-criteria-to-test map, risks, how to verify.

## Guardrails for all agents
- Stay inside your role. If a task needs another role, stop and say which agent should take it.
- Never push directly to the default branch; never merge your own PR.
- Never change CI gates, branch protection or these standards without explicit human approval.
- If requirements are ambiguous, ask in the issue/PR instead of guessing.

## Commands (run these; never claim success without running them)
- `make setup` • `make build` • `make test` • `make lint` • `make e2e` • `make run`
- Rules reference: `python docs/reference/dogfight_rules.py` regenerates `golden_vectors.json`

## Non-negotiable rules
1. **All scoring, handicap, quota, pairing and payout math lives in `src/Dogfight.Domain`** (pure C#, no I/O, integer whole dollars for money; `decimal` for handicaps/ratings). Never re-implement it in the API, SQL or React (the UI may *preview* points by calling a shared helper, but the server value wins).
2. **Business rules are numbered `BR-xx` in `docs/PRD.md`.** Cite them in test names and PR descriptions. If the PRD, the reference file and the code disagree, **stop and ask**. Never guess a rule.
3. **Test-first.** Write failing tests from the story's acceptance criteria, then implement. Never delete, skip or weaken tests or coverage thresholds to make a build pass.
4. **Server-side authorization on every endpoint** (fallback policy requires auth). Players can only touch their own scorecard. Email addresses are returned only in admin DTOs.
5. **One story per branch and PR**, with small diffs. Follow the PR template.
6. **No new dependency** without a one-line justification (why, maintenance status, license) in the PR.
7. **No real member data** anywhere (code, tests, seeds, logs, prompts). Use `@example.com` synthetic data.
8. Times are stored in UTC and shown in America/Chicago.
9. **Course numbers come only from `docs/reference/icc_course.json`** (via the seeder and the API). Never type a par, yardage, stroke index, rating or slope into code or tests by hand; load the JSON. ICC par is 71 (36/35), and tee order is the card order: Blue, Blue/White, White, White/Gold, Gold, Gold/Silver, Silver, Silver/Green, Green.
10. **Brand:** use the ICC assets and tokens as described in `.github/instructions/branding.instructions.md`. Don't invent new colors or modify the logo.

## Style
- C#: file-scoped namespaces, records for DTOs, `sealed` by default, async all the way, `CancellationToken` on every I/O method, ProblemDetails errors, no `#region`.
- TypeScript: no `any`, functional components, feature folders (`src/web/src/features/<feature>`), API types come only from the generated OpenAPI client.
- Prefer clear and boring code over clever code. Explain non-obvious decisions in a short comment that cites a BR or ADR.
