# Project: <name> — <one-line purpose>
## Stack
- Python 3.12 / FastAPI, TypeScript/React, Azure (Container Apps, Key Vault, Entra ID), Bicep
## Build / test / lint (always run before declaring done)
- `make setup` · `make test` · `make lint` · `make security`
## Engineering rules
- Plan first: for any change >1 file, write a short plan and wait for approval.
- Test-first: write/update failing tests before implementation; target ≥80% coverage on changed code.
- Small, reviewable changes; one concern per PR; Conventional Commits.
- Never invent APIs or packages — verify in docs or existing code.
## Security (non-negotiable)
- No secrets, keys, tokens, or connection strings in code; use Key Vault + Managed Identity.
- Validate all input; parameterized queries only; least-privilege RBAC.
- No customer data, PHI, or PII in code, tests, fixtures, or prompts — use synthetic data.
## Definition of Done
- Tests pass, lint clean, security scan clean, docs/ADR updated, PR template complete.