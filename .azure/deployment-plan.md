# US-0.3 deployment plan

Status: Ready for Validation (offline scope only). Provisioning and deployment NOT approved.

## Safety and dependencies

- Isolation verified with `git worktree list --porcelain`: this worktree is on
  its own branch, distinct from the shared checkout. The current story branch is
  `feat/us-0.3-infrastructure-deployment`.
- US-0.2 / PR #4 is green but requires human approval. Do not merge it or alter
  protection. Prepare US-0.3 as a stacked draft; do not advance to other stories.
- No Azure resource creation, deployment, paid validation or migration execution.

## Intended scope

Bicep and azd for Static Web Apps, Container Apps API, Azure SQL serverless,
Key Vault, ACS Email, Application Insights and user-assigned managed identity.
GitHub environment-scoped OIDC, test after successful main CI, approved production,
reviewed idempotent migrations, smoke tests and offline contract validation.

## Implementation plan and decisions

- [x] Read architecture, security and deployment conventions; use azd + Bicep.
- [x] Run five failing deployment acceptance tests before implementation.
- [x] Prepare shared per-environment infrastructure modules, no live resources.
- [x] Prepare environment-specific OIDC bootstrap; runtime and deploy identities
  are separate. No Owner role for CI, no SQL credentials, no SQL auth fallback.
- [x] Prepare CI-success-triggered test deployment and production approval.
  Both reusable workflow and caller verify the trusted main push SHA.
- [x] Prepare reviewed idempotent EF baseline, SQL comparison, migration bundle,
  isolated SQL test and bounded web/API liveness smoke.
- [x] Review cost drivers with official Microsoft pricing sources; see
  [deployment runbook](../dogfight/docs/DEPLOYMENT.md). No monetary figure is
  supplied without an actual subscription/offer, region, currency and usage.
- [x] Complete CI and security checks on implementation commit `2ca4b3c`.
- [ ] Complete human review.
- [ ] Complete all live acceptance after explicit cost/plan approval.

The proposed resources are SWA Free, Container Apps Consumption (0-2 replicas,
0.25 vCPU/0.5 GiB), ACR Basic, SQL GP serverless (0.5-1 vCore, auto-pause disabled,
32 GiB max), Key Vault Standard, ACS Email, Application Insights/Log Analytics
(30-day logs, 1 GiB/day workspace guardrail), and user-assigned managed identity.
SQL has seven-day PITR and four-week weekly backup retention. Actual charges and
regional availability remain unverified. SWA Free production suitability and
the public SQL individual-IP allow-list network plan require explicit review.
Weekly LTR prevents serverless auto-pause, so the owner must approve a revised
estimate including continuous SQL compute (at least 0.5 vCore per environment)
and backup storage before provisioning; no idle-compute savings are assumed.

No Entra External ID, game features, email sends, production warm-up schedule,
OpenTelemetry instrumentation or future business schema is implemented here.

## Validation checklist

- [x] Local Node deployment acceptance tests: six pass after implementation,
  including a red/green regression for the documented GitHub Environment shape.
- [x] Bicep 0.49.2 compiles main and OIDC bootstrap with no diagnostics.
- [x] PowerShell deployment scripts parse; `git diff --check` passes.
- [x] Actionlint 1.7.12 validates all changed workflows.
- [x] Official azd JSON schema validates `dogfight/azure.yaml` locally.
- [x] Read-only GitHub offline generator builds API and creates EF migration,
  idempotent SQL and package locks without Azure login or database access.
- [x] Full CI build, application tests, SQL integration, lint and security checks.
- [ ] azd package validation (schema validation above is complete).
- [ ] Azure context/environment setup, role verification against real identities,
  SKU availability, quotas and Azure Policy checks.
- [ ] Approved provision preview / what-if, Docker image build and live deployment.
- [ ] SQL Entra permissions, runtime SQL network access, smoke and restore proof.

`azure-validate` has been loaded. Its full validated status is NOT claimed:
authentication, provision preview and live checks are intentionally deferred.
The deployment runbook contains the required operator sequence.

## Local sandbox constraints

- Docker cannot read `C:\Users\crbutl\.docker\config.json` (sandbox denial) and
  has no reachable daemon.
- npm installation is denied at the worktree's `dogfight\node_modules\@vitest`.
- A checksum-verified temporary .NET 10 SDK is available, but local restore
  fails and SDK workload discovery reports denied Visual Studio COM access.
- Branch rename changed the branch successfully but could not update
  `C:\Source\VibeCoding\.git\config` under sandbox policy. No configuration
  write was retried. Pushes use `git push origin HEAD` without upstream writes.
- No shared-checkout files or unrelated untracked settings are edited. A
  temporary read-only GitHub generation workflow was removed after generation.

## Deployment approval gate

Before any cloud execution, the user must approve a completed deployment plan and
cost estimate based on an explicitly selected subscription, region and workload.
No monetary estimate is available yet. Cost approval is not inferred from approval
to implement this story.

## 7. Validation proof

- [Green implementation CI](https://github.com/cbutler105/VibeCoding/actions/runs/48644719069):
  commit `2ca4b3c`, five .NET tests, one front-end test, six deployment contracts,
  six Playwright cases; Docker build/liveness, Bicep compilation, reviewed SQL
  verification and lint/type/format pass. Backend 96%, Domain 100%, web 100%.
- [CodeQL](https://github.com/cbutler105/VibeCoding/actions/runs/48644719072):
  C# and JavaScript/TypeScript pass.
- [Dependency review](https://github.com/cbutler105/VibeCoding/actions/runs/48644719099): pass.
- Local: Bicep 0.49.2, Actionlint 1.7.12, PowerShell parser, official azd schema,
  deployment contracts and patch hygiene pass.
- Draft PR #6 targets the US-0.2 feature branch so its diff contains one story.
  After a human merges #4, retarget #6 to main and rerun checks. Do not merge this
  PR into the dependency branch. No merge or protection changes were performed.
- No live Azure validation, deployment or cost approval. Required owner decisions
  and bootstrap steps are listed in the deployment runbook.
