# ADR-0006: ICC scorecard is the course data source, and the app uses the ICC brand
**Status:** Accepted • **Date:** 2026-12-08

**Context.** The kit originally shipped with sample course values and an original "Dogfight" look. The product owner supplied the printed ICC scorecard (rev. 4/26) and asked that it be the base of the app's scorecard, with the club logo and style.

**Decision.**
1. **One source of truth for course data:** `docs/reference/icc_course.json`, transcribed from the card and checked by `validate_course` (every per-hole yardage for all 9 tee sets reconciles to the printed Out/In/Total). The EF Core seeder reads this JSON (embedded resource). `icc_course_seed.sql` is generated from it for ad-hoc use and is never hand-edited.
2. **Tee model follows the card:** 9 tee sets in card order (Blue, Blue/White, White, White/Gold, Gold, Gold/Silver, Silver, Silver/Green, Green). Each tee has Men and Ladies ratings (`TeeRating`, Ladies is null for Blue and Blue/White). Combo tees are seeded **inactive** (Q-11).
3. **Course handicap uses the week tee + rating set** (BR-02). Golden vectors now include 112 ICC tee × rating-set × index cases.
4. **Brand:** ICC navy (#1E2A55) is the primary color. The white monogram sits in the app bar, the full mark on sign-in and splash, and the full-card scorecard view mirrors the printed card. Assets and tokens live in `assets/brand/`.

**Why.** Hand-typed numbers in code are the most likely source of a wrong quota (and so wrong money). A single, validated, machine-readable file plus generated artifacts removes that risk. A familiar look builds trust with members who are used to the paper card.

**Consequences.**
- When the club reissues the card or is re-rated, update the JSON, rerun `dogfight_rules.py` (validates and regenerates vectors) and `generate_course_seed.py`, then open one PR.
- Earlier decision records for open questions Q-01..Q-13 start at **ADR-0007**.
- The logo is a trace from a photo. Replace it with the club's official vector art when available, and get the club's permission before the app is used beyond the private group (Q-13).
