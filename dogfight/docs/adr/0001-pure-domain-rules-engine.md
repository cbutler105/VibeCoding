# ADR-0001: Pure domain rules engine with golden vectors
**Status:** Accepted • **Date:** 2026-12-08

**Amendment:** [ADR-0012](0012-whole-dollar-money.md) supersedes only the
decimal-money choice below with integer whole-dollar money. The pure-domain
and executable-specification decisions remain accepted.

**Context.** Scoring, handicap, quota and payout math decide who gets paid. A single bug destroys trust, and AI-generated code can be subtly wrong.

**Decision.** All rules live in `Dogfight.Domain`, a plain C# library with no I/O, database, clock or framework dependencies. Money uses `decimal`. An executable specification (`docs/reference/dogfight_rules.py`) generates `golden_vectors.json`, and the C# tests must reproduce every vector. Rule changes require updating the PRD (BR-xx), the reference file, the vectors and an ADR together.

**Consequences.** Copilot gets an unambiguous target. Rules are testable in milliseconds. The UI and API only call the domain and never re-implement math (the front end may show *preview* points, but the server value wins).
