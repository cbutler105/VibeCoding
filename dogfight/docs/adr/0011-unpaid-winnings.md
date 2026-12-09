# ADR-0011: Q-05 - Preserve unpaid winnings as named liabilities
**Status:** Accepted | **Date:** 2026-12-08

**Context.** A winner may not collect their award immediately; this is different
from an unpaid buy-in or a plate with no winner.

**Decision.** Retain each named winner's award on an unpaid-winnings list until
the admin marks it disbursed. Carry the liability across weeks, never into
another game's pot. A configured plate without a confirmed eligible winner
blocks close for admin resolution.

**Why.** Uncollected money remains owed, not available to redistribute.

**Consequences.** Track buy-in and disbursement separately. Disbursement can be
marked after close without reopening; audit actor/time and status changes.
Award amount/winner changes still require reopening and reconciliation.
