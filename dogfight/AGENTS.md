# AGENTS.md: how any AI agent works in this repo

**Read first:** `.github/copilot-instructions.md`, `docs/PRD.md` (business rules BR-xx), `docs/BACKLOG.md`. Course data: `docs/reference/icc_course.json`. Brand: `assets/brand/`.

## Working loop (every story)
1. Pick **one** story. Restate it and list ambiguities. If a rule is unclear, **stop and ask**.
2. Plan the files, tests and risks.
3. **Red:** write failing tests from the acceptance criteria.
4. **Green:** the minimum code to pass. Then **refactor**.
5. Run `make test && make lint` (and `make e2e` for UI). Paste the summary of results.
6. Self-review against `docs/SECURITY_PLAN.md`, then open a PR using the template.

## Never
- Put scoring, quota, handicap, pairing or payout math outside `src/Dogfight.Domain`.
- Disable, skip or weaken tests, coverage gates, analyzers or security checks.
- Add a dependency without justification, commit secrets, or use real member data.
- Hand-type course numbers (par, yardage, stroke index, rating, slope) or alter the ICC logo files.
- Push to `main` or merge your own PR.

## Where things are
`src/Dogfight.Domain` rules • `src/Dogfight.Application` use cases • `src/Dogfight.Infrastructure` EF, email, outbox • `src/Dogfight.Api` endpoints • `src/web` React PWA • `tests/*` tests • `infra/` Bicep • `docs/` everything else.
