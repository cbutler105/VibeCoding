# US-0.3: infrastructure and deployment

## Status and boundaries

This is **offline preparation**, not permission to spend or deploy. US-0.2
(PR #4) must receive human approval and merge before this story can merge.
The deployment workflow becomes active only on the default branch. Do not merge
either PR yourself, bypass required checks, or relax branch/environment protection.

The same Bicep modules serve separate `dev`, `test`, and `prod` azd environments.
Use distinct resource groups and test/prod deployment identities. No subscription,
region, domain, budget, or cost approval is preconfigured.

The app remains a foundation skeleton: `/health` is explicitly anonymous, returns
only `{"status":"Healthy"}`, and proves process liveness, **not** SQL connectivity,
email deliverability or authorization. Business endpoints and External ID belong
to later stories. Application Insights resources and Entra ingestion configuration
are ready; application OpenTelemetry instrumentation belongs to US-12.1.
The first EF migration intentionally creates only migration history, not future
game tables or seed data.

## Proposed resources and cost review (not a quote)

Reviewed against Microsoft pricing pages on 2026-12-10. No monetary total can be
calculated responsibly until subscription/offer, currency, supported regions,
retention and expected usage are selected. **Nothing has been provisioned.**

| Resource / proposed configuration | Billable drivers and approval questions |
|---|---|
| [Static Web Apps](https://azure.microsoft.com/pricing/details/app-service/static/) Free | Confirm Free tier limits and lack of production SLA are acceptable; a Standard upgrade requires a new plan/estimate. PR previews disabled in this foundation. |
| [Container Apps](https://azure.microsoft.com/pricing/details/container-apps/) Consumption | API 0.25 vCPU / 0.5 GiB, 0-2 replicas; active/idle compute, request count and egress. Free grants are subscription-wide, not guaranteed savings for each environment. |
| [Azure SQL](https://azure.microsoft.com/pricing/details/azure-sql-database/single/) GP_S_Gen5 | 0.5-1 vCore, auto-pause disabled, 32 GiB maximum; compute is billed continuously, including at least the 0.5 vCore minimum while idle, plus allocated storage and backup/LTR storage. Seven-day PITR and four-week weekly backups. Weekly LTR is incompatible with serverless auto-pause. |
| [Container Registry](https://azure.microsoft.com/pricing/details/container-registry/) Basic | Registry is necessary for API images and has a recurring charge even when the API is idle; image storage/build/network charges may apply. |
| [Key Vault](https://azure.microsoft.com/pricing/details/key-vault/) Standard | Operations, retention and any future keys/certificates. Empty at bootstrap; managed identity, RBAC and purge protection enabled. |
| [ACS Email](https://azure.microsoft.com/pricing/details/communication-services/) | Sends, data volume, geography and quota. Azure-managed sender domain initially; no test email is sent by smoke tests. Custom-domain DNS verification is a later operator decision. |
| [Azure Monitor](https://azure.microsoft.com/pricing/details/monitor/) | Application Insights and Log Analytics ingestion, 30-day log retention, queries/export. Workspace daily cap 1 GiB is a guardrail, **not** a spending cap. Avoid PII/request bodies. |
| Identity / network / delivery | User-assigned identities; internet egress, runner minutes/storage and SWA deployment tooling. No private endpoints, NAT gateway or dedicated runner are included; add their costs before choosing them. |

The plan deliberately does not enable game-day minimum replicas yet. That
operating schedule, timezone, recurring compute cost and alert/budget thresholds
need owner approval. Do not assume that scale-to-zero makes the whole stack free.
Multiply persistent-resource and retention costs across environments. Review
Azure Policy, regional SKU availability, quotas and a pricing-calculator estimate
with the owner before any ARM validation, what-if, provisioning or deployment.

## Approval gates

From `dogfight`, `node scripts/deployment-gate.mjs --digest` prints the normalized
SHA-256 of Bicep, reviewed SQL, bootstrap, azd, Dockerfile and deployment scripts/
workflows. The user must review those files and the deployment plan, then explicitly
approve the cost estimate and plan. Record HTTPS links to those approvals.

Only a human operator should configure:

- `APPROVED_INFRA_DIGEST`: the digest of the reviewed implementation.
- `COST_APPROVAL_REFERENCE`: link to explicit cost approval for that environment.
- `DEPLOYMENT_PLAN_APPROVAL_REFERENCE`: link to explicit deployment-plan approval.

Both `azd up` hooks and CI deployment fail closed when approvals are missing or
the infrastructure digest changes. An app-only main commit can deploy
automatically under the approved plan; infrastructure/migration/script changes
require renewed approval. Approval references are attestations, not a substitute
for protected GitHub Environment configuration and human review.

## Operator prerequisites (perform only after approval)

1. Select the actual subscription/tenant, main service region, a supported SWA
   region, ACS data geography, and environment names (3-16 lowercase letters,
   digits or hyphens). Verify providers, policies and regional SQL capacity.
   Have Node 22.22.2+ in major 22, .NET 10, Docker, PowerShell 7, Azure CLI,
   Bicep 0.49.2 and azd 1.40.2 available.
2. Obtain an Entra **group** for SQL administration. The runtime identity must
   never be the SQL administrator. The provisioning operator needs subscription
   resource-group deployment rights and narrowly scoped role-definition/
   assignment rights for the target group and subscription-scoped role-definition
   and assignment rights for the reader bootstrap below; do not grant those
   administrative rights to the CI identity.
3. Create the approved `rg-<azd-environment-name>` resource group, then deploy
   `infra/bootstrap/oidc.bicep` into it with the exact repository and `test` or
   `prod` environment name. This is a separate, human-run bootstrap; it creates
   an environment-scoped deployment UAMI with Contributor and AcrPush **only in
   that resource group**, no Owner/User Access Administrator and no Graph rights.
   Then deploy `infra/bootstrap/deployment-reader.bicep` at subscription scope
   with its `principalId` parameter set to the OIDC bootstrap's `principalId`
   output, for example `az deployment sub create --location <region> --template-file infra/bootstrap/deployment-reader.bicep --parameters principalId=<principal-id>`.
   It grants only `Microsoft.Resources/deployments/read` at subscription scope
   so `azd env refresh` can read subscription deployment outputs; those outputs
   must not contain secrets. Repeat with a different identity/group for the other
   environment.
4. Configure GitHub Environments `test` and `prod` to allow **protected branches
   only** (main is protected). `prod` must require human reviewers, prevent
   self-review, and disable administrator bypass. Leave test ungated for automatic
   deployment. Before Azure login the workflow verifies protected branches,
   required reviewers and prevent-self-review using the documented REST response.
   Administrator-bypass configuration is a separate manual verification (the
   documented response does not expose it); record its verification with approval.
   YAML alone cannot create required reviewers. If the repository plan cannot enforce these
   protections, production deployment must remain disabled.
5. Set these **environment variables** (not credential secrets) in GitHub:

   | Variable | Source |
   |---|---|
   | `AZURE_ENV_NAME`, `AZURE_LOCATION` | Approved environment and region |
   | `AZURE_SUBSCRIPTION_ID`, `AZURE_TENANT_ID` | Selected Azure context |
   | `AZURE_CLIENT_ID` | That environment's OIDC bootstrap output |
   | The three approval values above | Explicit owner approval records |
   | `SQL_ALLOWED_IPS` | JSON array of approved individual IPv4 addresses |

   Federation subjects are exactly
   `repo:cbutler105/VibeCoding:environment:test` and
   `repo:cbutler105/VibeCoding:environment:prod`, not wildcard branches or forks.
   No client secret, publish profile or persisted SWA deployment token is stored.
   azd obtains any SWA deployment credential transiently through OIDC ARM access.
6. In the local azd environment also set `STATIC_WEB_APP_LOCATION`,
   `COMMUNICATION_DATA_LOCATION`, `SQL_ADMIN_GROUP_ID`, `SQL_ADMIN_GROUP_NAME`,
   `SQL_DEPLOYMENT_IDENTITY_NAME` and `SQL_DEPLOYMENT_PRINCIPAL_ID` (OIDC outputs),
   the Azure context and approval variables. Do not commit `.azure` environments.
   `SQL_ALLOWED_IPS` is a JSON array, not a comma-separated range. An empty array
   deliberately denies all SQL clients.
7. Approve a network plan. SQL is Entra-only, TLS >=1.2, public endpoint with
   **individual-IP firewall rules only**; no "allow Azure services" rule. Initially
   allow the SQL bootstrap operator's explicit address. After environment
   provisioning, inspect actual Container Apps outbound addresses and review/add
   the required addresses. Consumption egress can change; monitor/review it.
   For guaranteed fixed egress/private SQL, cost and approve VNet/NAT/private
   endpoint and runner changes first. Never broaden SQL to all Azure/internet.
8. As an approved SQL-admin-group member, install the maintained Microsoft
   `SqlServer` PowerShell module, version **22.4.5.1**, under the
   [Microsoft SQL Server PowerShell license terms](https://learn.microsoft.com/legal/sql/sql-server-powershell-license-terms), for the
   `postprovision` hook. `grant-sql-access.ps1` grants runtime **CONNECT only**,
   and the separate OIDC deployment principal `db_ddladmin`, `db_datareader` and
   `db_datawriter`, never SQL admin or `db_owner`. Future schema migrations must
   grant explicit runtime table permissions; AuditEvent must be insert-only.
   Object-ID/SID user creation avoids granting Graph Directory Readers.
9. After the above approval/setup, an authorized operator can run `azd up`.
   It provisions resources, removes obsolete `approved-*` SQL firewall rules,
   verifies the remaining approved rules, runs the SQL grant hook and deploys
   both services. The reconciliation preserves other rule names, including
   temporary migration rules. If provisioning or reconciliation fails, inspect
   and remove obsolete `approved-*` rules manually or retry approved provisioning
   before treating removed addresses as revoked.
   SQL firewall/administrator propagation can require an explicit retry of the
   failed hook; errors are not ignored. The initial public .NET sample image is
   replaced by azd's actual API image; repeat provisioning preserves
   `SERVICE_API_IMAGE_NAME`. No sample qualifies as a successful `/health` smoke.
   SQL grants happen before deployment; EF migrations are never run on API startup.

No commands in this runbook have been executed against Azure as part of this PR.
Before first use, complete `azure-validate` with the actual approved context and
plan; this story's offline compilation does not constitute cloud validation.

## Deployment and migration behavior

`deploy.yml` accepts only **successful CI push runs from main in this repository**.
It checks out that exact SHA, not a moving branch and not PR artifacts. The
reusable workflow repeats the trust check. Jobs have read-only contents and
job-scoped OIDC write and Actions read (for environment protection checks);
Actions are pinned to immutable commits. Deployments are
serialized without canceling a running migration.

The test environment deploys first; prod uses the same successful SHA after
test smoke and GitHub's manual production approval. Missing configuration fails
the job, rather than silently skipping deployment or reporting success.
The CI job also runs deployment contracts, Bicep compilation and reviewed SQL
comparison; existing coverage/CodeQL/dependency review gates remain in place.
Coverage collection includes all four production assemblies, not the tests or
SourceLink-enabled Testcontainers/Docker client packages. No production source,
generated migration or coverage threshold is excluded or lowered.

For every schema change:

1. Add an EF migration with the pinned local tool (`dotnet tool restore`).
2. Generate `dotnet ef migrations script --idempotent --project
   src/Dogfight.Infrastructure --startup-project src/Dogfight.Api --output
   infra/migrations/database.sql`, format C# with the existing formatter, and
   review the migration **and** SQL in the story PR. Do not edit the database by
   hand or add automatic `Database.Migrate` to API startup.
3. `pwsh scripts/migrate.ps1 -VerifyOnly` regenerates SQL without a database,
   normalizes line endings/UTF-8 and compares SHA-256 with the committed script.
   Different SQL blocks CI and deployment. The SQL integration test applies the
   reviewed script twice to a fresh Testcontainers SQL Server and checks history.
4. After approval, deployment builds a migration bundle from the same verified
   migration assembly. It applies the same EF operations/history guards using
   Entra authentication **before** replacing the API revision. An exact runner-IP
   firewall rule exists only for that run; `finally` and an `always()` cleanup
   step remove it. An operator must remove orphaned `gh-<run>-<attempt>` rules
   after a forcibly terminated runner (no firewall-rule TTL exists).
5. Expand/contract changes must keep the previous API compatible during migration.
   Destructive changes require explicit review, backup/restore planning and a
   separate approved release. Do not automatically roll back the database.

Smoke checks retry boundedly for scale-from-zero, require HTTPS and no redirects,
verify a built React page and `/health` Healthy JSON, and fail deployment on error.
They do not send email or exercise game/identity features that do not exist yet.
On failure, inspect logs and approve/redeploy a known-good app revision as needed;
do not disable tests or force production through.

## Local verification

From `dogfight`:

```text
node --test tests/deployment/*.test.mjs
az bicep build --file infra/main.bicep --outfile <temporary-output.json>
az bicep build --file infra/bootstrap/oidc.bicep --outfile <temporary-bootstrap.json>
az bicep build --file infra/bootstrap/deployment-reader.bicep --outfile <temporary-reader.json>
dotnet tool restore
pwsh scripts/migrate.ps1 -VerifyOnly
make build
make test
make lint
```

Testcontainers needs Docker; Azure compilation and SQL generation need no Azure
login. Post-deployment smoke, OIDC exchanges, actual SQL Entra permissions,
regional quota/policy validation and restore drills require the approved live
environment and remain separate acceptance evidence.

### Verified offline evidence (2026-12-10)

[CI run 48644719069](https://github.com/cbutler105/VibeCoding/actions/runs/48644719069)
on implementation commit `2ca4b3c` passed build, Bicep lint/compilation, reviewed
SQL comparison, non-root Docker image build/liveness, all five .NET tests
(including applying reviewed SQL twice), one front-end test, lint/type/format
checks, six deployment contracts and six Playwright cases. Backend coverage was
96%, Domain 100% and web 100%, with unchanged 85%/100%/80% gates.
Both CodeQL languages and dependency review also passed.

Actionlint and official azd JSON-schema validation passed locally. This is
**not** evidence of Azure deployment, live SQL Entra permissions, production
environment approval or live post-deploy smoke. PR #6 remains draft and stacked
on the still-unmerged PR #4.
