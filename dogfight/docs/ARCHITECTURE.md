# Dogfight — Architecture & Tech Stack

![Solution architecture](architecture.png)

## 1. First-principles design

Before choosing any technology, we reduced the problem to what is actually true:

| Fundamental truth | Design consequence |
|---|---|
| The **money and scoring math** is the only part where a bug costs real dollars and trust. | Put all rules in one pure, I/O-free domain library (`Dogfight.Domain`). Test it exhaustively against an executable specification (golden vectors). The UI never decides a number. |
| Golf courses have **bad cell coverage**. | Scorecard must work offline (PWA + local queue). The server is the authority when the phone reconnects. |
| Load is **tiny and bursty**: about 100 users for about 5 hours a week. | Serverless or scale-to-zero hosting with no clusters, caches or message brokers. Polling every 15 seconds beats real-time sockets for this load. |
| Users are **golfers on phones**, often in sunlight and gloved. | Big touch targets, high contrast, one-handed hole entry, and dark mode. |
| The builder has strong **C# and SQL** skills and dated front-end skills, and **Copilot** writes most of the code. | Keep the back end in C#/.NET and SQL (your strengths, easy to review). Use the most mainstream front-end stack (React + TypeScript), where Copilot is strongest, and constrain it with strict typing, linting and tests. |
| A game is a **state machine** (Draft → Finalized → In Progress → Scoring Closed → Closed). | Model state transitions explicitly. Every illegal transition is a tested error, not a hidden `if`. |
| Disputes happen ("I had a birdie on 7!"). | Append-only audit log of every change. Results are reproducible from stored inputs. |

**What we deliberately did *not* build:** microservices, event sourcing, Kubernetes, a native app, a payment processor, or real-time sockets. Each adds cost and failure modes without serving a fundamental need at this scale.

## 2. Tech stack

| Layer | Choice | Why (and how it maps to your background) |
|---|---|---|
| Front end | **React 19 + TypeScript (strict) + Vite** | Largest ecosystem and the best Copilot accuracy. TypeScript feels familiar to a C# developer (types, interfaces, generics). |
| UI components | **Tailwind CSS + shadcn/ui (Radix primitives)** | Accessible components you own as source code. Design tokens make light and dark mode trivial. |
| Server state | **TanStack Query** | Caching, polling every 15 seconds, retries and offline-aware mutations, without writing your own plumbing. |
| Forms & validation | **React Hook Form + Zod** | Typed forms. The Zod schemas mirror server validation. |
| Drag & drop | **dnd-kit** | Supports touch and **keyboard** drag (an accessibility requirement). |
| Offline / PWA | **vite-plugin-pwa (Workbox) + IndexedDB (Dexie)** | Installable app plus an offline score queue with background sync. |
| API client | **OpenAPI → generated TypeScript client** (`openapi-typescript` / `orval`) | The front end can't drift from the API contract. |
| Back end | **ASP.NET Core Minimal APIs on .NET 10 (LTS)** | Modern successor to the ASP.NET you know. Minimal ceremony, fast, first-class OpenAPI. |
| Validation | **FluentValidation** | Readable rules, one validator per request. |
| Data access | **EF Core 10 + Azure SQL** | Your SQL strength. Code-first migrations are reviewed in PRs. Use rowversion for concurrency. |
| Domain | **`Dogfight.Domain`** (plain C#, integer-dollar money, decimal handicaps/ratings, no dependencies) | The rules engine. 100% unit-tested. |
| Identity | **Microsoft Entra External ID** (email one-time passcode for players; passkey or MFA for admins) | No passwords to store. Free tier covers a club. |
| Email | **Azure Communication Services Email** + outbox table | Reliable sends that never block finalizing. |
| Hosting | **Azure Static Web Apps** (front end) + **Azure Container Apps** (API, scale to zero) | Low cost, PR preview environments and managed TLS. |
| Database | **Azure SQL Database serverless** (auto-pause disabled for weekly LTR) | Point-in-time restore and encryption at rest by default; compute is billed continuously. |
| Secrets | **Key Vault + Managed Identity** | Passwordless connection to SQL. No secrets in the repo. |
| Observability | **OpenTelemetry → Application Insights** | Traces, logs and alerts with PII scrubbed. |
| Infrastructure as code | **Bicep + Azure Developer CLI (`azd`)** | Repeatable environments. `azd up` for dev. |
| CI/CD | **GitHub Actions** with OIDC to Azure | No stored cloud credentials. Gated deploys. |
| Quality gates | **xUnit v3 + Shouldly, FsCheck (property-based), Testcontainers (SQL Server), Vitest + Testing Library, Playwright, axe-core, Stryker (mutation), CodeQL, Dependabot, secret scanning, gitleaks** | See [TEST_PLAN.md](TEST_PLAN.md) and [SECURITY_PLAN.md](SECURITY_PLAN.md). |
| Local dev | **VS Code + Dev Container** (.NET 10 SDK, Node 22 LTS, SQL Server container) | One-command setup and identical environments for you and Copilot's coding agent. |

> **Alternative considered:** Blazor (all C#). It's a good fit for your skills, but it's weaker for offline-first mobile PWAs and touch drag and drop, and Copilot is less accurate with it than with React. Recorded in [ADR-0002](adr/0002-react-typescript-pwa-frontend.md).

## 3. Repository layout (monorepo)

```
dogfight/
├── .devcontainer/                 # one-click dev environment
├── .github/                       # Copilot instructions, prompts, agents, workflows, templates
├── AGENTS.md
├── assets/brand/                 # ICC logo, PWA icons, favicon, tokens.css (copied into src/web/public/brand)
├── docs/                          # PRD, architecture, backlog, test & security plans, ADRs, mockups
│   └── reference/                 # dogfight_rules.py, golden vectors, icc_course.json (course source of truth)
├── infra/                         # Bicep modules + main.bicep, azure.yaml (azd)
├── src/
│   ├── Dogfight.Domain/           # pure rules: scoring, handicap, quota, grouping, pairs, payouts, game state machine
│   ├── Dogfight.Application/      # use cases (commands/queries), interfaces (IEmailSender, IClock, IGhinClient)
│   ├── Dogfight.Infrastructure/   # EF Core DbContext, migrations, IccCourseSeeder (reads icc_course.json), ACS email, outbox, GHIN adapter (stub)
│   ├── Dogfight.Api/              # Minimal API endpoints, auth policies, OpenAPI, rate limiting
│   └── web/                       # React PWA (Vite)
│       └── src/{app,features/<feature>,components/ui,lib,api}
└── tests/
    ├── Dogfight.Domain.Tests/     # unit + property-based + golden vectors
    ├── Dogfight.Api.Tests/        # integration tests (WebApplicationFactory + Testcontainers SQL)
    ├── Dogfight.Architecture.Tests/ # enforces layer rules (Domain has no dependencies)
    └── e2e/                       # Playwright (desktop, iPad, iPhone viewports) + axe
```

**Dependency rule (enforced by an architecture test):** `Api → Application → Domain` and `Infrastructure → Application`. `Domain` references nothing.

## 4. API surface (v1)

| Method & route | Role | Purpose |
|---|---|---|
| `GET /api/me` | any | Profile, role, current game assignment |
| `GET/POST/PUT/DELETE /api/players` | admin | Roster CRUD (email returned only to admins) |
| `GET/PUT /api/courses/{id}` • `/tees` • `/holes` • `/blue-plate-templates` | admin | Course setup |
| `POST /api/games` • `GET/PUT /api/games/{id}` | admin | Create and edit game details |
| `PUT /api/games/{id}/players` | admin | Select the field and week tees |
| `POST /api/games/{id}/groups:auto` • `PUT /api/games/{id}/groups` | admin | Auto-generate or save foursomes |
| `POST /api/games/{id}:finalize` • `:start` • `:close-scoring` • `:close` • `:reopen` | admin | State transitions (BR-11) |
| `POST /api/games/{id}/pairs:draw` | admin | Random pairs (BR-08) |
| `GET /api/games/{id}/scorecards/me` • `PUT .../holes/{n}` • `POST .../post` | player | Score entry (idempotent PUT with client request ID) |
| `PUT /api/games/{id}/scorecards/{gamePlayerId}/holes/{n}` | admin | Audited paper-card entry and posted-score corrections; closed results require reopen |
| `POST /api/games/{id}/blue-plates/{hole}/claims` | player | Claim a plate |
| `PUT /api/games/{id}/blue-plates/{hole}/winner` | admin | Confirm or override a plate winner |
| `PUT /api/games/{id}/payments/{gamePlayerId}` | admin | Paid flag and method |
| `GET /api/games/{id}/leaderboard` | any / viewer link | Leaderboard snapshot (ETag; poll every 15 seconds) |
| `GET /api/games/{id}/payouts` | admin (players see provisional) | Calculated payouts (BR-07) |
| `GET /api/winnings?disbursed=false` • `PUT /api/winnings/{awardId}/disbursement` | admin | Outstanding named awards across games; audited disbursement after close permitted |
| `GET /api/standings?season=2026` • `GET /api/games?status=closed` | any | History and season standings |

Conventions: JSON camelCase; `ProblemDetails` (RFC 9457) errors; `If-Match` with rowversion for admin edits; `Idempotency-Key` on score writes; UTC on the wire and Central Time in the UI.
Money is represented as integer dollars, never decimal strings or fractional JSON
numbers. Keep buy-in payment separate from winnings disbursement. Resolve
eligible net winners and reverse-hole ties before allocating four prize shares;
store named award liabilities independently of mutable disbursement status.

## 5. Key flows

**Score entry (offline-safe)**
1. The phone saves the hole to IndexedDB with a client request ID and shows the calculated points immediately (optimistic update).
2. The sync worker sends `PUT /scorecards/me/holes/{n}` when online.
3. The server validates the state (game In Progress, card not posted, caller owns the card), recalculates points with `Dogfight.Domain`, stores the result and the audit event, and returns the authoritative value.
4. If the server value differs (for example, the admin edited it), the client shows a conflict banner and the admin can resolve it.

**Finalize game**
Validate (BR-11), snapshot CH and quotas, set status to Finalized, write one `OutboxMessage` per player, then commit (one transaction). A background worker sends the emails and records the status. Failures retry with backoff and are visible to the admin.

## 6. Architecture Decision Records
- [ADR-0001](adr/0001-pure-domain-rules-engine.md): Pure domain rules engine with golden vectors
- [ADR-0002](adr/0002-react-typescript-pwa-frontend.md): React + TypeScript PWA front end (vs. Blazor / native)
- [ADR-0003](adr/0003-polling-over-websockets.md): 15-second polling instead of SignalR for v1
- [ADR-0004](adr/0004-entra-external-id-passwordless.md): Passwordless identity with Entra External ID
- [ADR-0005](adr/0005-azure-serverless-hosting.md): Static Web Apps + Container Apps + Azure SQL serverless
- [PRD decision register](PRD.md#11-decisions-and-remaining-open-questions): Q-01 through Q-10, ADR-0007 through ADR-0016
