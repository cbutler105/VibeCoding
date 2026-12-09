# ADR-0014: Q-08 - Four equal main-pot prize shares
**Status:** Accepted | **Date:** 2026-12-08

**Context.** The old model paid only individual overall and two pair categories.

**Decision.** Deduct confirmed Blue Plate awards, then allocate four equal base
shares: individual overall, front pair, back pair, whole-round pair.
Split each pair share between its members. One contestant may win multiple
categories; do not exclude an earlier category winner from subsequent categories.

**Why.** Adds the requested whole-round pair without omitting individual overall.

**Consequences.** ADR-0012 assigns residual dollars; ADR-0009 redirects blind
halves. At $400 less $96 plates, each share is $76 and each pair half is $38.
Update UI/API category lists, vectors and payout tests together.
