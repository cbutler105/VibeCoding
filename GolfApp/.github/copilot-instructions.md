# Project: GolfApp
## Declared stack
- Python 3.12 / FastAPI, TypeScript/React, Azure (Container Apps, Key Vault, Entra ID), Bicep
## Build / test / lint (required when configured)
- `make setup` · `make test` · `make lint` · `make security`
- The repository currently contains documentation and configuration scaffolding,
  not application code or a Makefile. Treat the stack as planned, not verified.
- Do not claim these commands passed when targets or tools are absent. Report
  missing validation explicitly; do not install tools for documentation-only work.
- Use Windows paths and PowerShell commands for local instructions.
## Engineering rules
- Plan first: for any change >1 file, write a short plan and wait for approval.
- Test-first: write/update failing tests before implementation; target ≥80% coverage on changed code.
- Small, reviewable changes; one concern per PR; Conventional Commits.
- Never invent APIs or packages — verify in docs or existing code.
- Read [agent workflow](../Agents.md), the relevant specifications under
  `Docs/specs/` when present, and [architecture](../Docs/ARCHITECTURE.md).
  If they are missing or empty, identify gaps rather than invent requirements.
- Reuse existing helpers and patterns. Preserve public API contracts and
  frontend/backend behavior unless a change is explicitly requested.
- Check Git status before editing; preserve unrelated changes.
## Security (non-negotiable)
- No secrets, keys, tokens, or connection strings in code; use Key Vault + Managed Identity.
- Validate all input; parameterized queries only; least-privilege RBAC.
- No customer data, PHI, or PII in code, tests, fixtures, or prompts — use synthetic data.
- Do not deploy, provision resources, change live data, or publish externally
  without explicit approval for that action and scope.
## Definition of Done
- Tests pass, lint clean, security scan clean, docs/ADR updated, PR template complete.
- Report checks actually performed, results, and remaining gaps. For
  documentation-only changes, check metadata and links without running app setup.

See [customization usage and sources](README.md) for discovery and attribution.