---
applyTo: "src/Dogfight.Domain/**,tests/Dogfight.Domain.Tests/**"
---
# Domain rules engine
- This project must not reference ASP.NET, EF Core, HTTP, file I/O or `DateTime.Now`. Inject `IClock` and `IRandomSource` instead.
- Money is always `decimal`. Never use `double` or `float` for money, handicap index or rating.
- Course handicap uses the player's **week tee and rating set (Men/Ladies)**, with that rating's course rating, slope and par (ICC par 71). Rounding is `MidpointRounding.AwayFromZero` (BR-02). Assert all `icc_course_handicap` golden vectors.
- Port `validate_course` (BR-15) as `CourseValidator`; a course that fails it can't be used by a game. A Ladies player can't be assigned a tee with no Ladies rating. Payout thirds and splits are truncated to the cent (`ROUND_DOWN`) and the remainder is reported (BR-07).
- Every public rule has: (1) golden-vector tests loading `docs/reference/golden_vectors.json`, (2) edge-case tests, and (3) an FsCheck property test for its invariants (see `docs/TEST_PLAN.md §4`).
- Model the game lifecycle as an explicit state machine (BR-11). Illegal transitions throw a domain exception with a clear message.
- Keep functions small and pure. Prefer immutable records.
