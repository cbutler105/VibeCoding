# ICC scorecard and brand update (2026-12-08)

What changed when the printed ICC scorecard (rev. 4/26) and logo were added. Copy these files over your repo (or unzip the full kit), then commit as one PR: `feat: ICC course data and brand (ADR-0006)`.

## New files
| File | What it is |
|---|---|
| `docs/reference/icc_course.json` | **Course source of truth**: 18 holes, par 36/35/71, men's and ladies' stroke index, yardages for all 9 tee sets, Men/Ladies rating and slope, Blue Plate template, local rules |
| `docs/reference/icc_course.schema.json` | JSON Schema for the course file (use in CI) |
| `docs/reference/icc_course_seed.sql` + `generate_course_seed.py` | Generated, idempotent Azure SQL seed (never hand-edit the SQL) |
| `docs/reference/ICC_SCORECARD.md` | Readable view of the card and how the app uses it |
| `docs/reference/source/*.jpg` | Photos of the card (provenance) |
| `assets/brand/` | ICC monogram and full logo (SVG + PNG, light and dark), PWA icons, favicon, `tokens.css`, usage README |
| `docs/adr/0006-icc-course-data-and-brand.md` | Decision record for the above |
| `.github/instructions/branding.instructions.md` | Copilot rules for logo, fonts, tokens and the full-card layout |
| `docs/mockups/08-scorecard-full-light.png` | Full scorecard modeled on the printed ICC card |

## Updated files
| File | Change |
|---|---|
| `docs/reference/dogfight_rules.py` + `golden_vectors.json` | Loads and validates the ICC course; worked example now on ICC pars (still +1 / +4 / +5); 112 new ICC course-handicap vectors (every tee × Men/Ladies × 7 indexes) |
| `docs/PRD.md` | BR-02 uses week tee + rating set; new BR-15 (course data integrity); FR-C1 seeded from JSON; tee order fixed to card order; data model adds `TeeRating` and ladies' stroke index; Q-11 to Q-13 |
| `docs/BACKLOG.md` | US-2.1 rewritten for the JSON seeder; new US-2.5 (ICC brand and theme) |
| `docs/TEST_PLAN.md` | ICC vectors and course-data tests (§5a) |
| `docs/DESIGN_SYSTEM.md` | Rebuilt around the ICC card: navy, Par band, serif club voice, logo rules, AA-checked tokens |
| `docs/ARCHITECTURE.md`, `README.md`, `AGENTS.md`, `.github/copilot-instructions.md`, `domain-rules` and `react-web` instructions | Point to the course JSON and brand kit; forbid hand-typed course numbers |
| `docs/mockups/01`–`07` | Restyled with the ICC brand and real course values |

## Corrections worth knowing
- **Tee order:** the card runs Blue → White → **Gold → Silver** → Green (Gold is longer than Silver). The earlier kit had Silver before Gold.
- **Par is 71**, not 72. Course handicaps in the old sample data were off by one stroke.
- Open-question ADRs now start at **ADR-0007**. Use that number in the "record decisions" Copilot prompt.
