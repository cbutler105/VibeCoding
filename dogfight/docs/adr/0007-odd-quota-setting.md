# ADR-0007: Q-01 - Admin-selectable odd-quota allocation
**Status:** Accepted | **Date:** 2026-12-08

**Context.** An odd quota cannot be divided evenly between nines.

**Decision.** Default the extra point to Back; allow the game admin to toggle
Front/Back in game settings. Snapshot the setting and resulting quotas at Finalize.

**Why.** Retains the normal club default without preventing other game settings.

**Consequences.** BR-03 and reference quota vectors cover 15 as 7/8 and 8/7.
Changing defaults later does not change finalized games.
