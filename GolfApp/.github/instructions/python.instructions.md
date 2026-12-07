---
description: 'Python and FastAPI conventions for GolfApp'
applyTo: '**/*.py'
---

# GolfApp Python conventions

- Target the project's declared Python 3.12 runtime. Confirm dependencies,
  package layout, and test commands from actual manifests before using them.
- Follow established naming, formatting, and helpers once code exists.
  Keep changes focused; do not introduce a framework or SDK solely because a
  public template uses it.
- Use accurate type annotations for new or changed interfaces. Validate
  external input at API boundaries using the project's chosen mechanisms.
- Keep FastAPI transport concerns separate from reusable domain logic when
  implementing endpoints. Do not invent endpoint contracts or golf rules
  absent from approved specifications.
- Do not block asynchronous handlers with synchronous I/O. Use the existing
  dependency and client lifecycle patterns when available.
- Catch specific, recoverable exceptions. Return deliberate HTTP errors for
  expected failures and sanitize unexpected failures; never swallow exceptions
  or return success-shaped fallback data.
- For changed HTTP calls, set explicit timeouts, check status codes, and handle
  pagination where applicable. Bound retries to transient failures and avoid
  retrying non-idempotent operations without safeguards.
- Keep secrets and personal data out of source, fixtures, and logs. Preserve
  authentication and authorization checks, including access to each resource.
- Write focused tests for changed behavior and boundary cases with synthetic
  data. Isolate network, identity, persistence, and cloud side effects.
- Run existing targeted tests and required configured checks. Report missing
  tools or test infrastructure instead of claiming unperformed validation.

Review and error-handling principles adapted from GitHub Awesome Copilot;
see [sources and licensing](../README.md#sources-and-licensing).