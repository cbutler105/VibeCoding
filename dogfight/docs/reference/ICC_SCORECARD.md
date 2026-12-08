# Inverness Country Club: course reference (scorecard rev. 4/26)

> **Source of truth for course data:** [`icc_course.json`](icc_course.json). This page is a readable view of it. The SQL seed ([`icc_course_seed.sql`](icc_course_seed.sql)) is **generated** from the JSON by [`generate_course_seed.py`](generate_course_seed.py). Never edit the SQL by hand.
> Photos of the printed card are in [`source/`](source) for provenance.

**Inverness Country Club** • Est. 1973 • #1 Country Club Drive, Birmingham, AL 35242 • 205-991-8610 • https://www.iccalabama.com

## Verification (run by `dogfight_rules.py` → `validate_course`)
- Every per-hole yardage for all **9 tee sets** (5 single + 4 combo) adds up to the printed Out / In / Total.
- Par is 36 out / 35 in / **71**. The men's and ladies' handicap rows are each a 1–18 permutation.
- Combo-tee yardages were read from the ▲/▼ markers on the card, and every one is the yardage of one of its two parent tees (also checked).
- Blue Plate holes line up with the layout: **2, 8, 14 are par 5s** (closest to pin with GIR), **3, 6, 11, 13 are the four par 3s**, and **18 is a par 4** (longest putt with GIR).

## Holes

| Hole | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | Out | 10 | 11 | 12 | 13 | 14 | 15 | 16 | 17 | 18 | In | Total |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Blue | 388 | 549 | 169 | 392 | 424 | 198 | 411 | 556 | 394 | **3481** | 456 | 176 | 398 | 194 | 543 | 422 | 380 | 455 | 316 | **3340** | **6821** |
| Blue/White *(combo)* | 388 | 549 | 152 | 371 | 424 | 198 | 380 | 533 | 394 | **3389** | 432 | 160 | 398 | 194 | 543 | 388 | 380 | 434 | 300 | **3229** | **6618** |
| White | 383 | 522 | 152 | 371 | 398 | 188 | 380 | 533 | 375 | **3302** | 432 | 160 | 377 | 183 | 524 | 388 | 359 | 434 | 300 | **3157** | **6459** |
| White/Gold *(combo)* | 383 | 493 | 133 | 335 | 398 | 188 | 380 | 533 | 327 | **3170** | 432 | 142 | 377 | 183 | 524 | 364 | 359 | 434 | 288 | **3103** | **6273** |
| Gold | 358 | 493 | 133 | 335 | 370 | 174 | 343 | 482 | 327 | **3015** | 382 | 142 | 357 | 166 | 453 | 364 | 334 | 386 | 288 | **2872** | **5887** |
| Gold/Silver *(combo)* | 358 | 459 | 114 | 310 | 370 | 174 | 304 | 482 | 327 | **2898** | 382 | 121 | 357 | 166 | 383 | 329 | 307 | 386 | 261 | **2692** | **5590** |
| Silver | 306 | 459 | 114 | 310 | 344 | 155 | 304 | 440 | 292 | **2724** | 317 | 121 | 325 | 123 | 383 | 329 | 307 | 368 | 261 | **2534** | **5258** |
| Silver/Green *(combo)* | 306 | 418 | 114 | 310 | 314 | 155 | 304 | 440 | 292 | **2653** | 317 | 121 | 325 | 123 | 383 | 329 | 275 | 368 | 187 | **2428** | **5081** |
| Green | 279 | 418 | 114 | 310 | 314 | 127 | 304 | 416 | 292 | **2574** | 317 | 121 | 235 | 123 | 383 | 298 | 275 | 327 | 187 | **2266** | **4840** |
| **Par** | **4** | **5** | **3** | **4** | **4** | **3** | **4** | **5** | **4** | **36** | **4** | **3** | **4** | **3** | **5** | **4** | **4** | **4** | **4** | **35** | **71** |
| Men's Hcp | 3 | 13 | 17 | 9 | 1 | 15 | 5 | 7 | 11 | **** | 2 | 14 | 4 | 8 | 10 | 12 | 16 | 6 | 18 | **** | **** |
| Ladies' Hcp | 13 | 5 | 17 | 11 | 1 | 15 | 3 | 7 | 9 | **** | 8 | 18 | 10 | 16 | 2 | 6 | 12 | 4 | 14 | **** | **** |

## USGA course and slope ratings

| Tee | Yardage | Men (rating / slope) | Ladies (rating / slope) | Par | Combo of (hole by hole) |
|---|---|---|---|---|---|
| Blue | 6,821 | 73.2 / 132 | — (not rated) | 71 | — |
| Blue/White | 6,618 | 72.3 / 131 | — (not rated) | 71 | 1:B 2:B 3:W 4:W 5:B 6:B 7:W 8:W 9:B 10:W 11:W 12:B 13:B 14:B 15:W 16:B 17:W 18:W |
| White | 6,459 | 71.6 / 129 | 77.7 / 138 | 71 | — |
| White/Gold | 6,273 | 70.7 / 126 | 76.3 / 133 | 71 | 1:W 2:G 3:G 4:G 5:W 6:W 7:W 8:W 9:G 10:W 11:G 12:W 13:W 14:W 15:G 16:W 17:W 18:G |
| Gold | 5,887 | 69.1 / 122 | 74.6 / 131 | 71 | — |
| Gold/Silver | 5,590 | 67.6 / 115 | 72.9 / 128 | 71 | 1:G 2:S 3:S 4:S 5:G 6:G 7:S 8:G 9:G 10:G 11:S 12:G 13:G 14:S 15:S 16:S 17:G 18:S |
| Silver | 5,258 | 66.1 / 111 | 71.0 / 124 | 71 | — |
| Silver/Green | 5,081 | 65.2 / 111 | 69.9 / 121 | 71 | 1:S 2:Gr 3:S 4:S 5:Gr 6:S 7:S 8:S 9:S 10:S 11:S 12:S 13:S 14:S 15:S 16:Gr 17:S 18:Gr |
| Green | 4,840 | 64.2 / 108 | 68.6 / 118 | 71 | — |

Combo column key: `hole:parent` where B = Blue, W = White, G = Gold, S = Silver, Gr = Green.

## Local rules (printed on the card)

- USGA Rules govern play except where modified by local rules.
- Follow cart usage instructions and directional signs. Replace divots, repair ball marks, and smooth bunkers.
- All yardages are measured to the center of the green.
- Out of bounds is defined by white stakes, the inside edge of all major roadways, and the inside edge of the poles holding the net on hole 17. Any ball coming to rest inside the tunnel on holes 1 and 8 is out of bounds.
- Please play in 4 hours or less.

## What the app does with this
- **Seeded course:** US-2.1 loads `icc_course.json` at first run (EF Core seeder). Admins can edit later (US-2.2); finalized games keep a snapshot.
- **Course handicap:** BR-02 uses the rating, slope and par of the player's **week tee** and **rating set** (Men or Ladies). Blue and Blue/White have no ladies' rating, so they are blocked for players on the Ladies set.
- **Combo tees** are seeded but **inactive by default**, because the weekly game uses the five single tees. An admin can turn them on (Q-11).
- **Scorecard UI** (mockups 05 and 08) mirrors the printed card: navy hole band, tee rows, Men's Hcp, grey Par band, Ladies' Hcp.
