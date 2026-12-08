---
applyTo: "src/Dogfight.Api/**,src/Dogfight.Application/**,src/Dogfight.Infrastructure/**,tests/Dogfight.Api.Tests/**"
---
# API and infrastructure
- Minimal APIs grouped by feature (`MapGroup`). Each endpoint declares an authorization policy (`AdminOnly`, `PlayerOrAdmin`, or explicit `AllowAnonymous` for the viewer link only).
- Validate every request with FluentValidation and return `ValidationProblem` (400). Use ProblemDetails for all errors.
- Admin edits use `If-Match` and the rowversion (409 on mismatch). Score writes are idempotent with an `Idempotency-Key`.
- Use EF Core with LINQ only. Raw SQL is not allowed unless parameterized and reviewed. Add a migration per schema change and review the generated SQL.
- Write an `AuditEvent` for every create, update or delete on players, games, groups, scores, claims, payments and payouts.
- Emails go through the outbox, never sent inline in the request.
- Integration tests use `WebApplicationFactory` + Testcontainers SQL Server + Respawn. Every new endpoint must be added to the authorization matrix test.
