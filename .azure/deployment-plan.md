# US-0.3 deployment plan

Status: Planning; offline implementation authorized, provisioning and deployment NOT approved.

## Safety and dependencies

- Isolation verified with `git worktree list --porcelain`: this worktree is on
  `agents/us-03-infrastructure-deployment`, distinct from the shared checkout.
- US-0.2 / PR #4 is green but requires human approval. Do not merge it or alter
  protection. Prepare US-0.3 as a stacked draft; do not advance to other stories.
- No Azure resource creation, deployment, paid validation or migration execution.

## Intended scope

Bicep and azd for Static Web Apps, Container Apps API, Azure SQL serverless,
Key Vault, ACS Email, Application Insights and user-assigned managed identity.
GitHub environment-scoped OIDC, test after successful main CI, approved production,
reviewed idempotent migrations, smoke tests and offline contract validation.

## Pending analysis

- Read architecture, security and deployment conventions.
- Write and run acceptance tests before implementation.
- Review service pricing drivers; no subscription, region or cost is assumed.
- Document bootstrap, cost approval, environment protection and SQL permissions.
- Validate locally, commit with required trailer and open a draft story PR if feasible.

## Deployment approval gate

Before any cloud execution, the user must approve a completed deployment plan and
cost estimate based on an explicitly selected subscription, region and workload.
No monetary estimate is available yet. Cost approval is not inferred from approval
to implement this story.
