# Dogfight — Security & Privacy Plan

## 1. What we protect
| Asset | Why it matters |
|---|---|
| Score, quota and payout integrity | Real money changes hands based on these numbers |
| Player personal data (name, email, handicap, GHIN number) | Privacy. Email is visible to admins only |
| Admin accounts | An admin can change every number |
| Audit trail | Settles disputes. Must be tamper-evident |
| Availability on game day | A Saturday outage means going back to paper |

## 2. Threat model (STRIDE)

| Threat | Example | Mitigation | Test |
|---|---|---|---|
| **S**poofing | Someone signs in as another player | Entra External ID email one-time passcode; admin passkey or MFA; short-lived tokens; no shared accounts | Auth tests; MFA policy check |
| **T**ampering | Player edits another card, changes their quota, or forges points | Server-side authorization on every call; server recalculates points (client values ignored); quota snapshot is read-only to players; rowversion concurrency | Authorization matrix; "client sends points=32" test is ignored |
| **T**ampering | Admin quietly changes a result | Every change audited (who, when, before, after); closed games are read-only; reopening requires a reason | Audit tests |
| **R**epudiation | "I never claimed that plate" | Append-only audit with user ID, timestamp and correlation ID | Audit tests |
| **I**nformation disclosure | Emails leak through the API or logs | Separate admin and public DTOs; email field only in admin DTOs; log scrubbing; no PII in telemetry | Contract test; log-scrub test |
| **I**nformation disclosure | IDOR: `GET /games/5/scorecards/123` | Resource-based authorization ("owner or admin"); IDs never trusted alone | Authorization matrix with "other player" persona |
| **D**enial of service | Flooding score or claim endpoints | ASP.NET rate limiting (per user and per IP); request size limits; scale-out ceiling; Azure DDoS basic | Rate-limit tests |
| **E**levation of privilege | Player obtains the admin role | Roles come from token app roles only, assigned by admins; no client-side role flags; least privilege | Policy tests |
| Supply chain | Malicious or abandoned npm or NuGet package | Dependabot, dependency review (block high or critical), lock files, Actions pinned by SHA, minimal dependencies, reviewed licenses | CI gates |
| Secrets | Connection string committed | Managed identity (no passwords), Key Vault, secret scanning + push protection, gitleaks pre-commit | CI gates |
| AI-generated code risk | Copilot invents an insecure pattern or package | Security instructions file, CodeQL, human + Copilot review, "no new dependency without justification" rule | PR checklist |

## 3. Security requirements (SR)
- **SR-01** HTTPS only, with HSTS, TLS 1.2 or later.
- **SR-02** Security headers: strict Content Security Policy (no inline scripts), `X-Content-Type-Options`, `Referrer-Policy: strict-origin-when-cross-origin`, `Permissions-Policy`, `frame-ancestors 'none'` (except the TV-mode route if it's embedded).
- **SR-03** CORS allow-list includes only the Static Web App origin(s).
- **SR-04** Every endpoint declares an authorization policy. `RequireAuthorization()` is the default (fallback policy), and anonymous access must be explicit.
- **SR-05** Input validation on every request (FluentValidation). Output encoding is React's default. Never use `dangerouslySetInnerHTML`.
- **SR-06** EF Core parameterized queries only. Raw SQL is banned unless reviewed and parameterized.
- **SR-07** Money and scores are calculated on the server. Money uses checked integer whole-dollar arithmetic; handicaps/ratings retain decimal precision (ADR-0012). Client-sent calculated values are ignored.
- **SR-08** Tokens: no tokens in localStorage. Use MSAL's in-memory or session cache, with refresh via MSAL.
- **SR-09** Errors return ProblemDetails with no stack traces in production. A correlation ID is logged.
- **SR-10** Logging: never log email, tokens or full request bodies. Structured logs carry IDs only.
- **SR-11** Audit events are append-only. The app's database role has no `UPDATE` or `DELETE` on `AuditEvent`.
- **SR-12** Data minimization: no date of birth, address, phone or payment card data. The app tracks payments; it doesn't process them.
- **SR-13** Data retention: player data is deleted or anonymized on request (admin "remove player" anonymizes historical records).
- **SR-14** Backups: point-in-time restore (≥ 7 days) plus a long-term weekly backup. Restore is tested quarterly.
- **SR-15** Viewer (TV) link is a long, random, revocable token with read-only scope that exposes no emails.
- **SR-16** Email: SPF, DKIM and DMARC on the sending domain. Templates contain no secrets and links go only to the app domain.
- **SR-17** Admin actions on money (payment toggles, overrides, close or reopen) require a recent sign-in (step-up after 12 hours).
- **SR-18** Winnings disbursement is admin-only, concurrency-protected and audited
  with actor/time. It may change after game close without changing award amounts,
  winners, the pot or standings. Result changes require reopening and reconciliation.

## 4. Secure SDLC gates (GitHub)
| Gate | When | Blocks merge? |
|---|---|---|
| Secret scanning + push protection | Every push | Yes |
| CodeQL (C#, JavaScript/TypeScript, `security-extended` queries) | Every PR + weekly | Yes, on high or critical |
| Dependency review | Every PR | Yes, on high or critical, or a disallowed license |
| Dependabot security updates | Continuous | — |
| Authorization matrix test | Every PR | Yes |
| Copilot code review + 1 human approval | Every PR | Yes |
| OWASP ZAP baseline scan | Nightly against *test* | Opens an issue |
| Bicep linter / PSRule for Azure | Every infrastructure PR | Yes |
| Threat model review | Each new epic | Checklist in PR |

## 5. Security tasks (backlog)
- [ ] **SEC-01** Fallback authorization policy + authorization matrix test generator (US-0.4)
- [ ] **SEC-02** Admin vs. public DTO separation + contract test that `email` never appears in non-admin schemas (US-3.1)
- [ ] **SEC-03** Rate limiting: scores 60/min/user, claims 10/min/user, auth endpoints per IP
- [ ] **SEC-04** Security headers middleware + CSP for the Static Web App (`staticwebapp.config.json`)
- [ ] **SEC-05** Managed identity to SQL + Key Vault. Remove all connection-string passwords
- [ ] **SEC-06** Enable secret scanning push protection, CodeQL, dependency review and Dependabot
- [ ] **SEC-07** Pin all GitHub Actions to commit SHAs and set least-privilege `permissions:` per workflow
- [ ] **SEC-08** Audit log append-only (DB permissions) + admin audit viewer
- [ ] **SEC-09** Log scrubbing processor (OpenTelemetry) + test
- [ ] **SEC-10** Step-up authentication for money actions (SR-17)
- [ ] **SEC-11** ZAP baseline nightly workflow
- [ ] **SEC-12** Privacy notice page + data deletion/anonymization flow (SR-13)
- [ ] **SEC-13** Backup/restore drill runbook (SR-14)
- [ ] **SEC-14** Incident runbook: revoke a session, rotate the viewer link, freeze a game

## 6. Copilot-specific guardrails
- `.github/instructions/security.instructions.md` applies to all files.
- Never paste real member data into prompts. Use the synthetic fixtures.
- New dependencies require a justification line in the PR (why, maintenance status, license).
- Copilot may not disable or skip tests, lower coverage thresholds, or weaken policies to make a build pass.
