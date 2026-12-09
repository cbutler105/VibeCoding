---
applyTo: "src/Dogfight.Domain/**,tests/Dogfight.Domain.Tests/**"
---
# Domain rules engine
- This project must not reference ASP.NET, EF Core, HTTP, file I/O or `DateTime.Now`. Inject `IClock` and `IRandomSource` instead.
- Money uses checked integer whole-dollar arithmetic only (ADR-0012). Handicap index and rating use `decimal`, never `double` or `float`.
- Course handicap uses the player's **week tee and rating set (Men/Ladies)**, with that rating's course rating, slope and par (ICC par 71). Rounding is `MidpointRounding.AwayFromZero` (BR-02). Assert all `icc_course_handicap` golden vectors.
- Port `validate_course` (BR-15) as `CourseValidator`; a course that fails it can't be used by a game. A Ladies player can't be assigned a tee with no Ladies rating. Divide the post-plate pot into four integer shares; floor pair halves and give all residual dollars to the individual overall winner (BR-07).
- Actual net ranks prizes; ties compare individual gross strokes or pair gross sums on holes 18 through 1 for every category. Fully identical cards block settlement for audited admin resolution. Both pair members and any blind donor must have paid buy-ins. Blind winning halves go to the individual winner (ADR-0008/0009/0013/0015).
- Every public rule has: (1) golden-vector tests loading `docs/reference/golden_vectors.json`, (2) edge-case tests, and (3) an FsCheck property test for its invariants (see `docs/TEST_PLAN.md §4`).
- Model the game lifecycle as an explicit state machine (BR-11). Illegal transitions throw a domain exception with a clear message.
- Keep functions small and pure. Prefer immutable records.
