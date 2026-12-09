# Dogfight — Development Plan (SDLC)

**Principle:** quality and correctness over speed. Copilot writes most of the code, while you own the requirements, review every PR, and let automated gates do the policing.

## 1. SDLC lifecycle used on this project
| Stage | Artifact | Owner | Exit gate |
|---|---|---|---|
| 1. Requirements | PRD.md (BR / FR / NFR), open questions resolved | You | Q-01…Q-10 recorded in ADR-0007…0016; Q-11…Q-13 confirmed or recorded defaults |
| 2. Design | ARCHITECTURE.md, ADRs, DESIGN_SYSTEM.md, mockups | You + Copilot (Plan mode) | Design review checklist (§6) |
| 3. Plan | BACKLOG.md → GitHub Issues + Project board | You | Stories meet Definition of Ready |
| 4. Build | Branch per story, TDD | Copilot (agent mode / coding agent) | Tests written first and green |
| 5. Verify | CI gates (TEST_PLAN, SECURITY_PLAN) | Automated | All checks green |
| 6. Review | Copilot code review + your approval | You | Definition of Done met |
| 7. Release | Deploy to test → UAT → prod (approval) | Pipeline + you | Smoke tests green |
| 8. Operate | Dashboards, alerts, backups | You | Weekly health check |

## 2. Release plan (2-week sprints, part-time pace)

| Sprint | Goal (demoable outcome) | Stories |
|---|---|---|
| **0: Setup** (1 week) | Repo, dev container, CI and an empty app deployed to test | US-0.1, US-0.2, US-0.3, US-0.5, SEC-05/06/07 |
| **1: Rules engine** | All math correct and proven, with no UI | US-1.1 … US-1.9 (golden vectors 100%, Stryker ≥ 90%) |
| **2: Identity + roster + course** | Admin signs in and manages players and the ICC course | US-0.4, US-2.1–2.4, US-3.1, SEC-01/02 |
| **3: Game setup** | Admin builds and finalizes a game; emails go out | US-4.1–4.4, US-11.1, US-7.1 |
| **4: Scoring** | Players score on their phones, including offline | US-5.1–5.5, US-6.1 |
| **5: Leaderboard + money** | Live board, plates, payouts, close game and unpaid-winnings tracking | US-8.1–8.2, US-6.2–6.3, US-9.1–9.3, US-9.5, US-7.2 |
| **6: Home, history, hardening** | Home page, standings, audit, security headers, observability | US-10.1–10.3, US-12.1–12.3, SEC-03/04/08–14 |
| **7: Release readiness** | Load test, restore drill, accessibility pass, **pilot game in parallel with paper** | US-12.4–12.6, US-8.3, US-9.4 |
| **Go-live** | First official Saturday on the app | — |

**Why the rules engine comes first (first principles):** everything else displays or stores those numbers. Proving them before any UI exists means every later screen is built on verified math.

## 3. One-time setup (your machine)
1. Sign in to GitHub with your work account and confirm Copilot access (covered earlier). For a **personal club project**, use a personal GitHub account and repo, not a Microsoft org. Your Microsoft-provided Copilot seat is intended to be used sparingly on personal projects. Consider a Copilot Pro/Pro+ plan for this hobby project and check the internal Copilot guidelines.
2. Install VS Code, Docker Desktop, Git and the GitHub CLI. Then add these VS Code extensions: GitHub Copilot Chat, Dev Containers, C# Dev Kit, ESLint, Playwright Test, Bicep.
3. Create the repo, copy this starter kit into it, commit and push.
4. Turn on: branch protection for `main`, secret scanning with push protection, Dependabot, code scanning (CodeQL) and Copilot code review (automatic on PRs).
5. Add the MCP servers in `.vscode/mcp.json`: GitHub, Microsoft Learn (Docs), Playwright and Azure.
6. Optional community add-ons from **github/awesome-copilot**: `security-and-owasp`, `playwright-typescript`, `spec-driven-workflow-v1`, `taming-copilot`, and the `tdd-red` / `tdd-green` / `tdd-refactor` and `se-security-reviewer` agents. Review each file before adding it, and keep the total instruction set small.

## 4. The Copilot working loop (per story)
1. **Create the issue** from BACKLOG.md (or ask Copilot: *"Create GitHub issues for Epic E1 from docs/BACKLOG.md"* through the GitHub MCP server).
2. **Plan:** open Copilot Chat in *Plan* mode and run `/plan-story US-1.3`. Review the plan (files, tests and risks) and edit it if needed.
3. **Red:** `/write-tests US-1.3` creates failing tests from the acceptance criteria. Run them and confirm they fail for the right reason.
4. **Green:** in *Agent* mode, run `/implement-story US-1.3`, which makes the tests pass with the minimum code.
5. **Refactor:** ask for a refactor pass with all tests still green.
6. **Self-review:** `/security-review` on the diff.
7. **PR:** the template checklist, then Copilot code review and your review. Merge when green.
8. **Larger or well-specified stories** can be assigned straight to **Copilot coding agent** (assign the issue to Copilot on GitHub). It works in its own branch and opens a PR for you to review.

**Prompting habits that raise quality**
- Give Copilot one story at a time and point to the exact files (`#file:docs/PRD.md`, `#file:src/Dogfight.Domain/...`).
- Use a premium reasoning model for planning and tricky logic, and a faster model for routine edits and tests.
- Ask "what's ambiguous in this story?" before "build it". Ambiguity becomes an open question, not a guess.
- Never accept code you can't explain. Ask Copilot to explain a diff in plain English and to point to the test that proves each behavior.
- Keep context fresh: start a new chat per story, so instruction files supply the standing context.

## 5. Definition of Ready (a story can start when…)
- [ ] Acceptance criteria are in Given/When/Then form, with business rules referenced
- [ ] Mockup or API contract exists if UI or API is involved
- [ ] Dependencies are done; open questions are resolved or have a recorded default
- [ ] Sized S/M/L (split if larger than L)

## Definition of Done
- [ ] Every acceptance criterion has an automated test, and the tests were written first
- [ ] All CI gates green (build, tests, coverage thresholds, lint/type check, CodeQL, dependency review, E2E smoke)
- [ ] No new warnings; no `TODO` without a linked issue
- [ ] Authorization covered in the matrix test (if an endpoint was added)
- [ ] Accessibility: axe clean, keyboard-operable, both themes checked (if UI)
- [ ] Docs updated (PRD/ADR/README) where behavior or decisions changed
- [ ] Copilot code review comments resolved, plus one human approval
- [ ] Deployed to *test* and smoke tested

## 6. Design review checklist (per epic)
- Does any rule or number get calculated outside `Dogfight.Domain`? (It must not.)
- What happens offline, on a slow network, or with two people editing at once?
- Who can call this, and how is it enforced on the server?
- What gets audited?
- What's the simplest thing that meets the requirement? (Remove anything that isn't needed.)

## 7. Recommendations to make it bulletproof
1. **Executable specification first.** The rules reference and golden vectors are your contract with Copilot. Any rule change goes through them.
2. **Snapshot everything at Finalize and Close.** Quotas, course ratings, payout inputs and rules version, so history never changes when settings do.
3. **The server is the single source of truth for numbers.** The client previews and the server decides.
4. **Idempotent score writes + offline queue.** No duplicate or lost scores on bad signal.
5. **Optimistic concurrency** on every admin edit. No silent overwrites between admins.
6. **Audit everything that touches money or scores.** Disputes end with a screenshot of the audit log.
7. **Mutation testing on the domain.** Proves the tests catch bugs, not just run lines.
8. **Pilot in parallel with paper** for 1–2 weeks before switching over.
9. **Paper fallback runbook.** If the app is down on Saturday, print the group sheet (PDF export) and enter scores afterwards.
10. **Keep the instruction files short and current.** Stale or conflicting instructions are the most common reason Copilot drifts.
11. **Small PRs** (under about 400 changed lines) review better and merge faster.
12. **Warm-up on game days.** A scheduled scale rule keeps the API warm Saturday 6 AM–6 PM.

## 8. Risks
| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| Rule ambiguity (odd quotas, ties, odd pairs) | High | High | Open questions with defaults; resolve before Sprint 1 ends |
| Official course ratings not entered correctly | Medium | High | Validation + admin review screen + pilot comparison |
| Members reluctant to use phones on course | Medium | Medium | Paper-card entry after the round; admin entry; large simple UI |
| Copilot generates plausible but wrong code | Medium | High | TDD, golden vectors, mutation tests, human review |
| Email deliverability | Medium | Medium | Custom domain with SPF/DKIM/DMARC; send status visible to admin |
| GHIN API access not granted | High | Low | Phase 2 only, behind an interface; manual entry works |
| Scope creep (more game types) | High | Medium | Phase 2 backlog; v1 is Dogfight only |
