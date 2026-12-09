# ADR-0015: Q-09 - Admin-confirmed buy-ins control prize eligibility
**Status:** Accepted | **Date:** 2026-12-08

**Context.** Playing and appearing on a leaderboard does not establish a paid buy-in.

**Decision.** Players remain visible but cannot win until the admin marks their
buy-in paid. Both real pair members must be paid; a blind donor must also be
paid. Only paid buy-ins contribute to the pot.

**Why.** Prevents prizes funded by participants from being awarded to unpaid entries.

**Consequences.** Filter eligibility before ranking winners and snapshot paid
status at close. Block settlement without eligible winners. Reopen before a
later buy-in change alters closed results. Winnings disbursement is separate.
