# Dogfight: ICC Weekly Game App (Starter Kit)

A mobile-first web app (iPhone, iPad and browser) for running the Inverness Country Club weekly **Dogfight** quota game: roster, foursomes, course handicaps and quotas, live scoring, Blue Plates, random pairs, buy-ins and payouts.

This kit holds the **requirements, design, plan and Copilot setup**. GitHub Copilot uses it to build the application step by step, test-first.

## Development environment (US-0.1)

The solution now contains the four empty .NET layers, three .NET test projects,
and an empty React application. There are no game features, authentication,
business database schema or live Azure resources yet. US-0.3 adds deployment
preparation and an empty EF migration baseline, not game features.

## Infrastructure and deployment (US-0.3)

See [the deployment runbook](docs/DEPLOYMENT.md) for Bicep/azd, cost drivers,
approval gates, environment-scoped OIDC, SQL permissions and reviewed migrations.
No Azure provisioning or deployment is authorized until the owner approves the
actual cost estimate and deployment plan. Test deployment follows successful
main CI; production additionally requires protected-environment human approval.

A **Dev Container** is a Docker-based development machine opened inside VS Code;
it supplies the tools without replacing your Windows installations. This one
contains .NET 10, Node 22, PowerShell, GNU Make, Azure CLI (`az`), Azure Developer
CLI (`azd`), and GitHub CLI (`gh`), alongside a SQL Server 2022 Developer container.

### Open and verify

1. Install/start Docker Desktop using Linux containers, install the VS Code
   **Dev Containers** extension, and have PowerShell 7 (`pwsh`) on the host PATH.
   Allow sufficient Docker memory for SQL Server (at least 2 GB for SQL alone).
2. In VS Code choose **File > Open Folder**, select this `dogfight` directory,
   then **Ctrl+Shift+P > Dev Containers: Reopen in Container**.
3. Wait for setup and browser downloads to finish. The first open generates an
   ignored `.env` with a random local SQL password. Never commit or share it.
4. Open **Terminal > New Terminal**, then run:

   ```sh
   make build
   make test
   make lint
   make e2e
   make db-check
   ```

   Expected: zero build warnings/errors, passing .NET tests including reviewed
   SQL migration idempotency against Testcontainers, one
   passing React smoke test, clean lint/format checks, six passing browser tests
   (desktop/iPhone/iPad, light/dark), and SQL returning `Ready = 1`.
5. Run `make run`, open **Ports**, and click the browser icon for **5173**.
   You should see **Dogfight** and **Development environment ready. Game features
   are not implemented yet.** The empty API also listens on **5050**; `/` returns
   **404**, intentionally; `/health` is anonymous process liveness.
   **Ctrl+C** stops the development servers.

`make setup` can be rerun to restore the committed dependency locks. Make is just
a short command dispatcher; its targets invoke the same PowerShell script, so
`pwsh -File .\build.ps1 test` is the Windows equivalent when using matching local
.NET 10 and Node 22.22.2+ (within major 22) tools, as required by the locked jsdom
version. `make test` covers the new scaffold, not the Python executable
specification or future game behavior.

### Restricted-network package feeds

The default container uses the public npm and NuGet feeds. If your organization
requires approved package proxies, create an ignored `.devcontainer/.env` before
rebuilding the container:

```dotenv
DOGFIGHT_NPM_REGISTRY=https://your-approved-feed.example/npm/
DOGFIGHT_NUGET_SOURCE=https://your-approved-feed.example/nuget/v3/index.json
```

Use the feeds already approved/configured on your host, not arbitrary mirrors.
The npm setting applies during image build (including Node feature installation)
and at runtime; the NuGet setting applies to package restoration. These settings
select sources; they do not configure authentication. Do not put credentials in
feed URLs or build arguments. Never disable TLS verification.

The npm lockfile uses public npm tarball URLs, preserving locked versions and
integrity hashes. npm can substitute the configured registry for these standard
URLs; organization-specific tarball URLs would bypass that registry selection.

### Verification status (2026-12-09)

- Using isolated Windows .NET 10 and Node 22 tools, `build.ps1 setup` restored
  the locked dependencies successfully. Build completed with zero warnings or
  errors; all three .NET tests, the React test, lint/type/format checks, and
  all six browser/accessibility tests passed.
- The final Dev Container image and exact post-create command passed using
  approved host package proxies configured only in the ignored local file.
  Direct public-feed access fails on this host too; no TLS checks were disabled.
- Inside the final container, build and incremental rebuild completed with zero
  warnings/errors. All three .NET tests, the React test, lint/type/format checks,
  and all six browser/accessibility tests passed without changing test timeouts.
  Git resolved the repository root correctly and no orphaned test processes
  remained after the browser suite.
- SQL Server became healthy and `make db-check` returned `Ready = 1`.
  After the browser suite, `make run` served the frontend with HTTP 200 and the
  intentionally empty API with HTTP 404. Both validation services were stopped.
- The coding-agent setup workflow is at the repository root, with Dogfight
  working-directory and cache/SDK paths checked locally. Its execution on GitHub
  remains unverified until the workflow is committed, pushed, and run.

Copilot code review falls back to the same setup workflow when no separate
`copilot-code-review.yml` is present. Each setup command explicitly enters
`dogfight`; do not replace this with job-level working-directory defaults, which
were not applied by the review runner in run `48817532106`.

US-0.1 implementation and container acceptance are verified and ready for review.
It is not closed or merged: human review and GitHub setup-workflow execution
remain pending. The CI pipeline and test-environment deployment are separate
Sprint 0 stories, US-0.2 and US-0.3.

### Layout, dependencies, and boundaries

- `Dogfight.sln`, `Directory.Build.props`, `global.json`, and `.editorconfig`
  provide shared compiler/style settings. Warnings fail the .NET build.
- The API references Infrastructure only as its **composition root** (the place
  that will wire implementations to interfaces); business dependencies still
  follow Architecture section 3. Domain has no project/package dependencies.
- Root npm **workspaces** share one dependency lock and resolve dependencies for
  the frontend and sibling `tests/e2e` directory. TypeScript strict checking also
  covers the Playwright configuration and E2E tests.
  Container `node_modules` directories use Linux Docker volumes for reliable
  worker/browser startup and to keep platform-specific packages separate from
  Windows installations. Setup assigns only those volume roots to `vscode`.
  The container uses Docker's init process to reap exited browser/dev-server
  children so stale process IDs cannot block later Vite starts.
- In the container, .NET's `UseArtifactsOutput`/`ArtifactsPath` settings put build
  outputs under `/home/vscode/.cache/dogfight-artifacts`, away from Windows
  bind-mount timestamp/ownership restrictions and host build outputs.
  `make run` resolves the API's actual output path through MSBuild. Recreating the
  container discards these generated outputs; rerun `make build` afterwards.
- xUnit v3 runs the .NET placeholders; `WebApplicationFactory` starts the API
  in-process for its smoke test. Vitest/Testing Library test React without a real
  browser; Playwright and axe check rendering and basic accessibility in browsers.
  ESLint, TypeScript, Prettier, and .NET formatting/analyzers enforce code quality.
  These are development/test dependencies, not game functionality. TypeScript 6
  is retained because the selected ESLint integration does not yet support 7.
- SQL is reachable as `sql:1433` only on the container network; it is not published
  to the host. Its data persists in the Compose project's `sql-data` volume.
  Keep the matching `.env`: changing the file alone does not reset SQL's stored
  password. The Compose project is named `dogfight-dev`; do not run a second copy
  against that same project name.
- The container mounts the `VibeCoding` repository at `/workspaces/VibeCoding`
  and opens `/workspaces/VibeCoding/dogfight`. Mounting the repository root keeps
  `.git` available even though VS Code opens the nested application folder.
  Setup trusts only that Git directory inside the container to handle Windows
  bind-mount ownership; it does not change host Git settings or trust all paths.
- The dev container mounts Docker's socket to support `make db-check`. Only
  trusted project code should run there: that socket grants host Docker access.
- GitHub requires coding-agent setup at the repository root:
  [`../.github/workflows/copilot-setup-steps.yml`](../.github/workflows/copilot-setup-steps.yml).
  Dogfight remains in the `VibeCoding` monorepo; the workflow runs commands in
  `dogfight` and resolves SDK/lockfile inputs relative to the repository root.
  This is setup only, not Sprint 0 CI or deployment.
- Lockfiles pin application packages. Container base images and tool features use
  supported release tags and can receive upstream updates on rebuild.

## Start here
1. Read **[docs/PRD.md](docs/PRD.md)** and answer the open questions (§11). Each one has a recommended default.
2. Course data is **done**: the ICC scorecard (rev. 4/26) is captured in [docs/reference/icc_course.json](docs/reference/icc_course.json) and verified ([readable view](docs/reference/ICC_SCORECARD.md)). The ICC logo, icons and theme tokens are in [assets/brand/](assets/brand/README.md).
3. Follow **[docs/DEVELOPMENT_PLAN.md](docs/DEVELOPMENT_PLAN.md)** §3 (one-time setup), then §4 (the Copilot loop), sprint by sprint.

## What's in the kit
| Path | Purpose |
|---|---|
| `docs/PRD.md` | Requirements: roles, business rules BR-01…BR-15, page-by-page requirements, NFRs, data model, open questions |
| `docs/ARCHITECTURE.md` + `architecture.png` | First-principles design, tech stack, repo layout, API surface, key flows |
| `docs/adr/` | Architecture Decision Records (why each major choice was made) |
| `docs/BACKLOG.md` | Epics → features → user stories (Given/When/Then) → tasks, ready for Copilot |
| `docs/DEVELOPMENT_PLAN.md` | SDLC stages, sprint plan, Definition of Ready/Done, Copilot workflow, risks, hardening tips |
| `docs/TEST_PLAN.md` | Test pyramid, gates, critical E2E journeys, property invariants, golden vectors |
| `docs/SECURITY_PLAN.md` | STRIDE threat model, security requirements, CI security gates, security task list |
| `docs/DESIGN_SYSTEM.md` + `docs/mockups/` | Look and feel, light/dark tokens, components, and screenshots of every page |
| `docs/reference/dogfight_rules.py` + `golden_vectors.json` | **Executable specification** of all scoring and payout math, including ICC course handicaps. The C# code must match it exactly |
| `docs/reference/icc_course.json` (+ schema, generated SQL seed, `ICC_SCORECARD.md`, `source/` photos) | **ICC course data**: 18 holes, 9 tee sets, Men/Ladies ratings, Blue Plate template, local rules |
| `assets/brand/` | ICC monogram and logo (SVG/PNG, light and dark), PWA icons, favicon, `tokens.css` |
| `.github/copilot-instructions.md`, `AGENTS.md` | Standing instructions Copilot reads automatically |
| `.github/instructions/*.instructions.md` | Path-specific rules: domain, API, React, branding, testing, security |
| `.github/prompts/*.prompt.md` | Reusable slash commands: `/plan-story`, `/write-tests`, `/implement-story`, `/security-review` |
| `.github/agents/rules-guardian.agent.md` | Read-only reviewer for any change to the money and scoring math |
| `.github/pull_request_template.md`, `ISSUE_TEMPLATE/` | Enforce the Definition of Done on every PR and story |
| `.vscode/mcp.json` | MCP servers: GitHub, Microsoft Learn, Playwright, Azure |

| `.github/agents/planner.agent.md` | Refines stories + Given/When/Then acceptance criteria | Issues / planning docs |
| `.github/agents/architect.agent.md` | Design notes and ADRs | `docs/` only |
| `.github/agents/test-engineer.agent.md` | Writes failing tests first (red) | Test folders + minimal stubs |
| `.github/agents/tdd-developer.agent.md` | Makes tests pass, refactors (green/refactor) | Production code (never tests) |
| `.github/agents/code-reviewer.agent.md` | Correctness, TDD integrity, design review | Read-only |
| `.github/agents/security-reviewer.agent.md` | OWASP / secrets / dependency review | Read-only |
| `.github/agents/devops.agent.md` | CI gates, pipeline, dev environment | CI/build files only |
| `.github/agents/project-manager.agent.md` | Flow tracking, blockers, status reports | Labels/comments only |

## Screens (prototype mockups)
| | |
|---|---|
| ![Home](docs/mockups/01-home-light.png) | ![Leaderboard](docs/mockups/06-leaderboard-dark.png) |
| ![Game setup](docs/mockups/03-game-setup-light.png) | ![Scorecard](docs/mockups/05-scorecard-mobile.png) |
| ![Full ICC card](docs/mockups/08-scorecard-full-light.png) | ![Course & awards](docs/mockups/04-course-awards-light.png) |

All screens: `01-home` (light/dark) • `02-players` • `03-game-setup` • `04-course-awards` • `05-scorecard-mobile` (light + dark) • `06-leaderboard` (light/dark) • `07-payouts` • `08-scorecard-full` (ICC card layout). Course values are the real ICC card; player names and numbers are fictional.

## Install
1. Copy the `.github` folder into the root of your repository.
2. Fill in the **Stack** section of `.github/copilot-instructions.md` (language, test framework, commands, folders).
3. Commit on a branch, open a PR, merge to the default branch.
4. Refresh https://github.com/copilot/agents. The agents appear in the agent dropdown; in VS Code they appear in the chat agent picker.

## Before you rely on it
- **Tool names:** verify the `tools:` aliases against GitHub's "Custom agents configuration" docs for your environment. `github/*` assumes the GitHub MCP server is available; remove it if not.
- **Enforce in CI, not just prompts:** have the **devops** agent set up required checks (tests, coverage threshold, lint, security scan), branch protection, required human approval, and CODEOWNERS on test folders.
- **Command-line subagents:** repo instructions are not passed to custom subagents by default, so each agent file repeats its critical rules.

## Workflow per story
1. **planner** → acceptance criteria, label `ready-for-tests`
2. **architect** (only if structural) → design note
3. **test-engineer** → failing tests
4. **tdd-developer** → passing code + PR
5. CI gates run
6. **code-reviewer** + **security-reviewer** comment
7. Human approves and merges
8. **project-manager** → status reports across the backlog

Pilot on one small story first; tighten the instructions where an agent drifted, then scale.