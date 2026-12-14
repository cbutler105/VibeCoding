# ADR-0005: Azure Static Web Apps + Container Apps + Azure SQL serverless
**Status:** Accepted • **Date:** 2026-12-08

**Decision.** The front end runs on Static Web Apps (CDN, TLS, PR previews). The API runs in a container on Azure Container Apps (consumption plan, scale to zero, minimum 1 replica during scheduled play windows to avoid cold starts). Data is in Azure SQL Database serverless with auto-pause disabled because weekly long-term retention is required; compute is billed continuously. Infrastructure is defined in Bicep and deployed with `azd` from GitHub Actions using OIDC.

**Why.** Cost tracks actual use (a few hours a week). There are no servers to patch. Point-in-time restore is built in, and the setup matches Microsoft-recommended patterns.

**Consequences.** The first request after idle may be slow. Mitigate with scheduled warm-up (cron scale rule) on game days.
