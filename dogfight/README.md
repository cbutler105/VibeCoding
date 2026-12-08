# Dogfight: ICC Weekly Game App (Starter Kit)

A mobile-first web app (iPhone, iPad and browser) for running the Inverness Country Club weekly **Dogfight** quota game: roster, foursomes, course handicaps and quotas, live scoring, Blue Plates, random pairs, buy-ins and payouts.

This kit holds the **requirements, design, plan and Copilot setup**. GitHub Copilot uses it to build the application step by step, test-first.

## Start here
1. Read **[docs/PRD.md](docs/PRD.md)** and answer the open questions (§11). Each one has a recommended default.
2. Enter the **official ICC scorecard** values (rating, slope and yardage per tee, par and stroke index per hole). The mockups use sample values.
3. Follow **[docs/DEVELOPMENT_PLAN.md](docs/DEVELOPMENT_PLAN.md)** §3 (one-time setup), then §4 (the Copilot loop), sprint by sprint.

## What's in the kit
| Path | Purpose |
|---|---|
| `docs/PRD.md` | Requirements: roles, business rules BR-01…BR-14, page-by-page requirements, NFRs, data model, open questions |
| `docs/ARCHITECTURE.md` + `architecture.png` | First-principles design, tech stack, repo layout, API surface, key flows |
| `docs/adr/` | Architecture Decision Records (why each major choice was made) |
| `docs/BACKLOG.md` | Epics → features → user stories (Given/When/Then) → tasks, ready for Copilot |
| `docs/DEVELOPMENT_PLAN.md` | SDLC stages, sprint plan, Definition of Ready/Done, Copilot workflow, risks, hardening tips |
| `docs/TEST_PLAN.md` | Test pyramid, gates, critical E2E journeys, property invariants, golden vectors |
| `docs/SECURITY_PLAN.md` | STRIDE threat model, security requirements, CI security gates, security task list |
| `docs/DESIGN_SYSTEM.md` + `docs/mockups/` | Look and feel, light/dark tokens, components, and screenshots of every page |
| `docs/reference/dogfight_rules.py` + `golden_vectors.json` | **Executable specification** of all scoring and payout math. The C# code must match it exactly |
| `.github/copilot-instructions.md`, `AGENTS.md` | Standing instructions Copilot reads automatically |
| `.github/instructions/*.instructions.md` | Path-specific rules: domain, API, React, testing, security |
| `.github/prompts/*.prompt.md` | Reusable slash commands: `/plan-story`, `/write-tests`, `/implement-story`, `/security-review` |
| `.github/agents/rules-guardian.agent.md` | Read-only reviewer for any change to the money and scoring math |
| `.github/pull_request_template.md`, `ISSUE_TEMPLATE/` | Enforce the Definition of Done on every PR and story |
| `.vscode/mcp.json` | MCP servers: GitHub, Microsoft Learn, Playwright, Azure |

## Screens (prototype mockups)
| | |
|---|---|
| ![Home](docs/mockups/01-home-light.png) | ![Leaderboard](docs/mockups/06-leaderboard-dark.png) |
| ![Game setup](docs/mockups/03-game-setup-light.png) | ![Scorecard](docs/mockups/05-scorecard-mobile.png) |

All screens: `01-home` (light/dark) • `02-players` • `03-game-setup` • `04-course-awards` • `05-scorecard-mobile` (light + dark) • `06-leaderboard` (light/dark) • `07-payouts`. Sample names and numbers are fictional.
