---
applyTo: "**"
---
# Security (applies to all files). See docs/SECURITY_PLAN.md
- No secrets, keys, connection strings or tokens in code, config, tests or docs. Use managed identity and Key Vault.
- Authorize on the server, for every request, against the resource (owner or admin). Never trust IDs, roles or calculated values sent by the client.
- Validate all input; encode all output; use parameterized data access only.
- Never log PII (email, names in bulk), tokens or request bodies. Log IDs and correlation IDs.
- Keep the admin DTO and public DTO separate. `email` must never appear in a non-admin response.
- GitHub Actions: pin to commit SHA and use least-privilege `permissions:`.
- Do not add packages that are unmaintained or have known high or critical CVEs. Justify every new dependency.
- If a requested change would weaken a security control, say so and propose a safe alternative instead.
