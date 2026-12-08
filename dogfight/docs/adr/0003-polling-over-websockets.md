# ADR-0003: 15-second polling for the live leaderboard (v1)
**Status:** Accepted • **Date:** 2026-12-08

**Context.** About 100 concurrent viewers update the leaderboard during a round. Golfers' scores change roughly once every 12–15 minutes per group.

**Decision.** Clients poll `GET /leaderboard` every 15 seconds with an `ETag`. An unchanged board returns `304 Not Modified`, so the cost is negligible.

**Why.** It's simpler, works through flaky mobile networks, needs no extra service (the Azure SignalR free tier caps concurrent connections well below 96 players), and it scales to zero. Freshness of 15 seconds meets NFR (≤ 30 seconds).

**Revisit when** viewers exceed 500 or sub-second updates become a requirement (switch to SignalR).
