# ADR-0012: Q-06 - Integer-dollar money and deterministic residuals
**Status:** Accepted | **Date:** 2026-12-08

**Context.** The previous cents-based specification does not match club payouts.

**Decision.** All money inputs, storage, arithmetic, API output and display use
integer whole dollars. Divide the main pot into four shares using integer
division; divide pair shares into integer halves. Give every residual dollar
to the resolved individual overall winner. No fractional payouts.

**Why.** Simple cash settlement with exact conservation of the pot.

**Consequences.** Supersedes only the decimal-money portion of ADR-0001.
Handicap/rating calculations still use decimal precision; Pace is unchanged.
Reference monetary vectors now contain JSON integers, not decimal strings.
All prize ties must be resolved first (ADR-0013).
