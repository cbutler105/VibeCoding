# Copilot instructions: Dogfight (ICC weekly quota-game app)

## What this repo is
A mobile-first PWA and .NET API that runs the Inverness Country Club weekly "Dogfight" quota game: roster, foursomes, quotas, live scoring, Blue Plates, random pairs, payouts. Requirements: `docs/PRD.md`. Backlog: `docs/BACKLOG.md`. Architecture: `docs/ARCHITECTURE.md`. Course data: `docs/reference/icc_course.json` (ICC scorecard rev. 4/26; readable view in `docs/reference/ICC_SCORECARD.md`). Brand and tokens: `assets/brand/` and `docs/DESIGN_SYSTEM.md`.

## Stack
- Back end: .NET 10, ASP.NET Core Minimal APIs, EF Core 10, Azure SQL, FluentValidation, xUnit v3 + Shouldly + FsCheck, Testcontainers.
- Front end (`src/web`): React 19, TypeScript (strict), Vite, Tailwind + shadcn/ui, TanStack Query, React Hook Form + Zod, dnd-kit, Dexie (IndexedDB), Vitest + Testing Library + MSW, Playwright.
- Infrastructure: Bicep + azd, GitHub Actions (OIDC).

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

## Definition of Done
See `docs/DEVELOPMENT_PLAN.md#definition-of-done`. In short: tests first and green, gates green, authorization matrix updated, axe clean in light and dark themes, docs/ADR updated.

## Style
- C#: file-scoped namespaces, records for DTOs, `sealed` by default, async all the way, `CancellationToken` on every I/O method, ProblemDetails errors, no `#region`.
- TypeScript: no `any`, functional components, feature folders (`src/web/src/features/<feature>`), API types come only from the generated OpenAPI client.
- Prefer clear and boring code over clever code. Explain non-obvious decisions in a short comment that cites a BR or ADR.
