---
applyTo: "tests/**,src/web/**/*.test.ts,src/web/**/*.test.tsx,tests/e2e/**"
---
# Testing
- Name tests `Method_Scenario_ExpectedResult` (C#) or `it('should … when …')` (TypeScript), and include the story or BR ID, for example `[Trait("Rule","BR-03")]`.
- Use Arrange-Act-Assert with one behavior per test. Use builders (`PlayerBuilder`, `GameBuilder`) instead of large literal setups.
- Unit tests make no network, database or clock calls (inject fakes). Integration tests use Testcontainers, not in-memory EF.
- Every bug fix starts with a failing regression test.
- Playwright: use role- and label-based locators (no CSS selectors), run on iPhone, iPad and Desktop projects, and run an axe check on every page visited, in both themes.
- Use synthetic data only (`@example.com`).
