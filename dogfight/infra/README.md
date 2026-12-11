# Infrastructure deployment

This directory is an offline deployment definition. Do not run `azd provision`,
`azd up`, or a deployment until the product owner has approved the environment
and its cost plan. The GitHub workflow validates changes but skips both deploy
jobs unless the repository variable `AZURE_DEPLOYMENT_APPROVED` is explicitly
set to `true`. Production also requires required reviewers on the GitHub
`production` environment.

The template provisions Static Web Apps (Free), Container Apps on the
consumption profile, an Azure SQL serverless database, Key Vault, ACS
Communication/Email resources, Application Insights with a Log Analytics
workspace, ACR Basic, and separate runtime and GitHub deployment identities.
ACR, SQL, telemetry ingestion/retention, and email can incur charges. Estimate
and approve costs for the selected region and usage before enabling deployment.

## Bootstrap checklist

1. Choose distinct Azure resource groups/environments for `test` and
   `production`, and review the resulting resource, networking, retention, and
   cost choices.
2. Create each local azd environment and set `AZURE_LOCATION`,
   `GITHUB_REPOSITORY` (`cbutler105/VibeCoding`), `SQL_ADMIN_OBJECT_ID`, and
   `SQL_ADMIN_DISPLAY_NAME` before the initial `azd provision`. Use a human
   Entra identity; no SQL password is created.
3. Use a temporary, authorized bootstrap principal for the first provision.
   The template outputs `AZURE_DEPLOYMENT_CLIENT_ID` and creates a federated
   credential for `repo:<owner/name>:environment:<test|production>`. Configure
   that identity as `AZURE_CLIENT_ID` and set `AZURE_TENANT_ID`,
   `AZURE_SUBSCRIPTION_ID`, `AZURE_LOCATION`, and `AZURE_RESOURCE_GROUP` in
   each GitHub environment.
   The deployment identity is scoped to the app, Static Web App, and registry
   resources rather than the subscription.
4. Provision the environments only after the cost and deployment plan has
   explicit approval. Set the repository variable `AZURE_DEPLOYMENT_APPROVED`
   to `true` only after that approval. Configure required reviewers on the
   GitHub `production` environment before enabling it.
5. After provisioning, the workflow runs its Bicep and application checks,
   deploys `main` to test, and then waits at the protected production
   environment. Deploy jobs use `azd deploy`, not `azd up`, so a normal app
   deployment does not reprovision infrastructure.

The app and deploy identities are intentionally distinct. SQL uses Entra-only
authentication, and Container Apps uses its managed identity for ACR pulls,
Key Vault access, and SQL connection authentication. SQL and Key Vault public
network access are disabled by default. This repository does not yet provision
private connectivity; before enabling either service, approve a private
network design or explicitly enable its separate public-access parameter.
Entra authentication remains mandatory for SQL.

## Database migrations

The current application scaffold has no EF Core `DbContext` or migrations, so
there is no database principal or migration SQL to apply yet. When a schema is
introduced, provision the app identity as a least-privilege contained SQL user,
generate an EF idempotent migration script, check it into the deployment
change, and have it reviewed before adding its execution to the gated
deployment. Do not use startup-time `Database.Migrate()` or an unreviewed live
migration.
