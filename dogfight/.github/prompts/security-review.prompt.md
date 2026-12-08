---
agent: ask
description: Review the current changes against the security plan
---
Review the current diff (#changes) against #file:docs/SECURITY_PLAN.md and #file:.github/instructions/security.instructions.md.
Check: authorization on each new or changed endpoint (including IDOR), input validation, PII in responses and logs, secrets, raw SQL, client-trusted values (especially points, quotas and money), new dependencies, and GitHub Actions permissions.
Report findings as a table: severity (High/Med/Low), file:line, issue, fix. Say clearly if nothing was found.
