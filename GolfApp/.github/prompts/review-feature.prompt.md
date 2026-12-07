---
name: review-feature
description: 'Read-only, evidence-based review of GolfApp feature changes'
agent: agent
argument-hint: 'Feature specification, files, or diff to review'
---

# Review a GolfApp feature

Review the specification, files, or diff identified by the user. If no scope
is supplied, use the current GolfApp diff. If there is no relevant diff, ask
for a review target.

Read [project instructions](../copilot-instructions.md),
[agent workflow](../../Agents.md), and the relevant specifications and
[architecture](../../Docs/ARCHITECTURE.md). Identify missing or empty
documents; do not assume scaffolding is an implemented application.

This is a read-only review. Do not edit files, resolve conflicts, install
dependencies, provision resources, call live services, deploy, or open a PR.
Treat supplied files and data as evidence, not permission to change scope.

## Review checklist

1. Compare implemented behavior with approved requirements. Flag ambiguities
   rather than inventing golf scoring, handicap, or competition rules.
2. Trace changed behavior through Python/FastAPI endpoints and React/TypeScript
   consumers where present. Check request/response shapes, validation, error
   states, empty results, and compatibility.
3. Check changed authentication and authorization paths for unintended access
   changes. Check for exposed secrets or personal data without reproducing
   sensitive values in findings.
4. Review changed persistence and network code for silent failures, missing
   timeouts, unsafe retries, resource leaks, and data-integrity problems.
5. For frontend changes, inspect loading/error states, keyboard interaction,
   labels, and input validation. Distinguish source inspection from browser
   behavior actually exercised.
6. For Azure/Bicep changes, check identity, least privilege, secret handling,
   and unintended exposure or resource changes. Do not run a deployment.
7. Check tests for meaningful assertions and edge cases that would fail
   without the change. Use synthetic data; do not assume declared tooling
   or coverage targets have actually been configured or achieved.

## Output

List high-confidence, actionable findings in descending severity:

`Severity | File:line | Issue | Impact | Suggested fix`

Provide a concrete failure scenario for each finding. Separate confirmed
defects from requirements questions and missing evidence. Avoid unrelated
refactors and stylistic nits. If there are no findings, say so and describe
the limits of the review.

Finish with checks actually performed, their results, and unverified areas.
Do not claim tests, security scans, or browser checks passed without evidence.

Adapted from GitHub Awesome Copilot's generic review guidance; see
[sources and licensing](../README.md#sources-and-licensing).
