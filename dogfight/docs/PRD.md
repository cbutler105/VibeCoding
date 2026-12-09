# Dogfight — Product Requirements Document (PRD)

| | |
|---|---|
| **Product** | Dogfight: weekly quota-game manager for Inverness Country Club (ICC) |
| **Version** | 1.0 (MVP / Release 1) |
| **Owner** | Craig Butler (product owner and game administrator) |
| **Status** | Q-01 through Q-10 accepted; remaining decisions in [Section 11](#11-decisions-and-remaining-open-questions) |
| **Course data** | [ICC scorecard rev. 4/26](reference/ICC_SCORECARD.md) → [`reference/icc_course.json`](reference/icc_course.json) (BR-15) |
| **Companion docs** | [ARCHITECTURE.md](ARCHITECTURE.md) • [BACKLOG.md](BACKLOG.md) • [TEST_PLAN.md](TEST_PLAN.md) • [SECURITY_PLAN.md](SECURITY_PLAN.md) • [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md) |

> **For GitHub Copilot:** this document is the source of truth for *what* to build. Business rules are numbered (`BR-xx`) and must be cited in code comments, tests and PR descriptions. The executable version of every rule is in [`reference/dogfight_rules.py`](reference/dogfight_rules.py), and its expected outputs are in [`reference/golden_vectors.json`](reference/golden_vectors.json). If this PRD and the reference file disagree, **stop and ask**. Do not guess.

---

## 1. Problem and outcome

The weekly ICC "Dogfight" is run on paper: an admin hand-builds foursomes, calculates each player's handicap and quota, collects $20 buy-ins, tracks Blue Plate claims by word of mouth, and totals cards after the round. Mistakes in quota or payout math cost money and goodwill.

**Outcome:** one app, on phone, iPad and browser, that:
1. sets up the game in under 10 minutes,
2. calculates every quota and payout exactly,
3. shows a live leaderboard during the round, and
4. produces a trusted, auditable result when the game closes.

### Success measures
| Measure | Target |
|---|---|
| Admin time to set up a 5-foursome game | ≤ 10 minutes |
| Scoring and payout math errors | **0** (enforced by golden-vector tests) |
| Players who enter scores in-app (vs. paper) | ≥ 70% by week 6 |
| Leaderboard freshness during play | ≤ 30 seconds |
| Weekend availability (Sat/Sun 6 AM–8 PM) | ≥ 99.5% |

---

## 2. Users and roles

| Role | Who | Can do | Cannot do |
|---|---|---|---|
| **Game Admin** | 1–3 club organizers | Everything: roster, course, game setup, quotas, groups, payments, payouts, corrections, close game | — |
| **Player** | Club members in the game | View home, leaderboard, own group; enter and edit **own** scores until posted; claim Blue Plates; view own profile | See other players' email; change handicaps, tees, quotas or groups; edit another player's card (unless group scorer, see Q-04) |
| **Viewer** (optional) | Clubhouse TV / spectators | Read-only leaderboard via a share link | Anything else |

Authorization is **enforced on the server** for every request. Hiding a button in the UI is not security.

---

## 3. Glossary

| Term | Definition |
|---|---|
| **Handicap Index (HI)** | The player's USGA/GHIN index, for example 11.6 (plus handicaps such as +2.1 are stored as −2.1) |
| **Course Handicap (CH)** | Strokes for a specific tee, derived from HI, slope, course rating and par (BR-02) |
| **Quota** | Points a player must earn: `36 − CH` (BR-03), split into front and back quotas |
| **Points** | Earned per hole from gross score vs. par (BR-01) |
| **Net (+/−)** | Points earned minus quota, per nine and for the round |
| **Pace** | Live-only measure: points earned − quota × (holes played ÷ 18) |
| **Foursome / Group** | Up to 4 players sharing a tee time |
| **Blue Plate** | Side award on specific holes (closest to pin, longest putt), $12 each |
| **Combo tee** | A blended tee set from the ICC card (Blue/White, White/Gold, Gold/Silver, Silver/Green) that uses one parent tee's yardage on each hole and has its own rating and slope |
| **Rating set** | Which USGA rating row applies to a player: **Men** or **Ladies** (the card's labels) |
| **Random Pair** | Two players drawn at random from the whole field whose net scores are combined |
| **Posted** | A player has submitted a complete 18-hole card; it becomes read-only to them |
| **Finalized** | Admin has locked the groups and quotas; emails go out |
| **Closed** | Admin has confirmed results and payouts; the game becomes history |

---

## 4. Business rules (the heart of the app)

> All math lives in one pure C# library (`Dogfight.Domain`) with no database, UI or clock dependencies, and it is tested against the golden vectors.

### BR-01 Hole points (gross score vs. par)
| Result | Strokes vs. par | Points |
|---|---|---|
| Hole in one | strokes = 1 (any par) | **32** (overrides all other results) |
| Albatross / double eagle | −3 (or better, if not a hole in one) | 16 |
| Eagle | −2 | 8 |
| Birdie | −1 | 4 |
| Par | 0 | 2 |
| Bogey | +1 | 1 |
| Double bogey or worse | ≥ +2 | 0 |

- BR-01a: Scores are **gross**. The handicap is already reflected in the quota, so no strokes are subtracted per hole.
- BR-01b: Valid strokes per hole are 1–15. An empty value means "not played yet", never 0.

### BR-02 Course handicap (World Handicap System)
`CH = HI × (Slope ÷ 113) + (Course Rating − Par)`, rounded to the nearest whole number, with .5 rounding away from zero (implemented as `MidpointRounding.AwayFromZero` on `decimal`; see golden vectors).
- Calculated from the **tee the player is playing that week** and the player's **rating set** (Men or Ladies), not the preferred tee. Par is the course par for that rating (ICC: 71).
- ICC example (golden vectors `icc_course_handicap`): HI 11.6 → Blue (73.2/132) **16**, White (71.6/129) **14**, Gold (69.1/122) **11**, Silver (66.1/111) **6**, Green (64.2/108) **4**.
- The admin may override CH for a game. Overrides are flagged in the UI and recorded in the audit log.

### BR-03 Quota
- `Quota = QuotaBase − CH` with `QuotaBase = 36` (configurable per game).
- BR-03a: The quota is never below 0. A quota of 0 triggers a warning to the admin.
- BR-03b: The admin selects Front or Back for odd-quota allocation in game settings, default Back. The selected nine gets the extra point: quota 15 is 7/8 by default or 8/7 with Front selected (Q-01, ADR-0007).
- BR-03c: Plus handicaps produce quotas above 36, which is valid.
- BR-03d: The odd-quota setting and quota values are **snapshotted** when groups are finalized. Later roster or default-setting changes never alter a finalized game.

### BR-04 Round result
- `FrontNet = FrontPoints − FrontQuota`, `BackNet = BackPoints − BackQuota`, `TotalNet = FrontNet + BackNet`.
- **Worked example (golden vector `brief-worked-example-icc`, played on the ICC layout):** quota 20 (10/10). Front: 5 pars, 1 bogey, 3 doubles = 11 points → **+1**. Back: 3 pars, 1 birdie, 4 bogeys, 1 double = 14 points → **+4**. Round = **+5**.
- Ranking: highest actual `TotalNet` wins, never raw points or live Pace. Pair categories use the sum of actual front, back or total net, respectively (Q-02, ADR-0008). Ties are handled by BR-09.

### BR-05 Live leaderboard
- Sorted by **Pace** (points − quota × holes played ÷ 18, one decimal place). After a player posts, Pace equals `TotalNet`.
- Shows position (with "T" for ties), player, tee, group, thru, points, quota, front net (after 9), pace and estimated winnings.

### BR-06 Blue Plates
- Configured per course and game: hole, type (closest to pin / longest putt), "GIR required" flag and amount (default $12).
- ICC defaults: holes 2 (CTP, GIR), 3 (CTP), 6 (CTP), 8 (CTP, GIR), 11 (CTP), 13 (CTP), 14 (CTP, GIR), 18 (longest putt, GIR).
- BR-06a: A player claims a plate from their scorecard. **The most recent claim becomes the current leader** (later groups can beat earlier ones). Every claim is kept in history with a timestamp.
- BR-06b: A player can claim only on a hole they have scored. If GIR is required, the app asks "Did you hit the green in regulation?" (yes is required to claim).
- BR-06c: The admin confirms or overrides every plate winner, including longest putt; corrections are audited. Closed-game winner changes require reopening (Q-04/Q-10, ADR-0010/0016).
- BR-06d: Every configured plate requires a confirmed eligible winner before settlement. A plate with no winner blocks close pending admin resolution; it is not redistributed or rolled over. An awarded prize not yet collected remains owed to its named winner (BR-07, Q-05).

### BR-07 Pot and payouts
1. `Pot = PaidPlayers × BuyIn` (only players marked **paid** count; default buy-in $20).
2. `BluePlateTotal` is the sum of configured whole-dollar plate awards (ICC default: 8 × $12). All must have confirmed eligible winners.
3. `Remainder = Pot − BluePlateTotal`; `Share = Remainder // 4` using integer division:
   - **Individual overall:** highest `TotalNet` → one share
   - **Front-nine pair:** highest combined front net → one share
   - **Back-nine pair:** highest combined back net → one share
   - **Whole-round pair:** highest combined total net → one share
4. Each pair member receives `Share // 2`. All residual dollars from dividing the pot and pair shares go to the individual overall winner. Reverse-hole tie-breaks select one winner per category (BR-09); no automatic tied-prize splits. The same person or pair may win multiple categories.
5. If `BluePlateTotal > Pot`, the app blocks closing and asks the admin to resolve it.
6. All monetary inputs, intermediate calculations, storage, API values and displays use **integer whole dollars**, with no fractional or decimal money. Handicaps and live Pace retain their required decimal precision. Payouts are calculated only on the server and stored with inputs and rules version (ADR-0012/0014).
7. Buy-in status and winnings-disbursement status are separate. Uncollected awards stay on the unpaid-winnings list across weeks until an admin marks the named player paid; record actor/time and audit changes. This never contributes money to a later pot. Disbursement status may change after game close without reopening; the award itself may not (ADR-0011).
8. Only players whose buy-in the admin has marked paid are prize-eligible. Both real pair members must be paid; a blind donor must also be paid. Resolve eligibility and winners before allocating awards, snapshot buy-in status at close, and block settlement with no eligible winner. Later changes affecting closed results require reopening (ADR-0015).

Golden example: 18 paid × $20 = $360; 8 plates = $96; remainder $264; each share $66; individual winner $66; each member of each of the three winning pairs $33.
Rounding example: 17 paid × $20 less $96 leaves $244; share $61; six pair-member awards of $30 leave $3 residual, so the individual winner receives $64.

### BR-08 Random pairs
- Generated by the admin after groups are finalized, using a cryptographically secure random generator. The seed and timestamp are stored for audit and the draw can be re-run by the admin until the first tee time.
- Pairs ignore foursomes (anyone can be paired with anyone).
- If the field is odd, the unpaired player gets a blind-draw partner from another eligible paid player, never themselves. The donor retains their original pair. For each front, back or whole-round prize won by the blind pair, the real member receives their half; the blind half goes to the individual overall winner, not the donor (Q-03, ADR-0009).
- Pair score = sum of both players' actual net for front, back and total. Both cards, including a blind donor's card, participate in reverse-hole tie-breaks.

### BR-09 Ties
For tied prize-category net, compare recorded gross strokes at hole 18, then 17, continuing backward through hole 1 until one contestant wins. Lower gross strokes wins for individuals; lower sum of both partners' gross strokes wins for pairs, including blind pairs. All prize categories, including front-nine pairs, use this same 18-to-1 order. With multiple tied contestants, retain only the lowest scorers at each hole. No per-hole handicap adjustment, best-ball comparison, new on-course playoff or automatic prize split is used. If still identical through hole 1, block settlement for an audited admin resolution (Q-07, ADR-0013).

### BR-10 Foursome auto-generation
1. Sort selected players by tee in card order (Blue → Blue/White → White → White/Gold → Gold → Gold/Silver → Silver → Silver/Green → Green), then by HI.
2. Fill groups in order, using as many groups of 4 as possible and the rest as groups of 3 (for example 18 players = 4/4/4/3/3). Never create a group of 1 or 2, except a 5-player field (3 + 2).
3. Assign tee times from the start time at a configurable interval (default 10 minutes; valid window 7:00 AM–6:00 PM).
4. Limits: maximum 24 groups and 96 players per game.
5. The admin can drag and drop players between groups, change tees, override CH or quota, and add or remove tee times until **Finalize**.

### BR-11 Game lifecycle (state machine)
`Draft → Finalized → In Progress → Scoring Closed → Closed`
- **Draft:** everything editable by the admin.
- **Finalize:** validates (every player has a tee, CH and quota; no group > 4), snapshots quotas, sends emails (BR-12), and locks groups.
- **In Progress:** starts at the first tee time. Players enter scores. The admin may still correct anything (audited).
- **Scoring Closed:** the admin closes scoring. Players can no longer edit. The admin reviews plates, payments and payouts.
- **Closed:** results published to history and season standings. Scores, winners and award amounts are read-only; the admin can reopen with a reason (audited). Marking an existing award disbursed is permitted after close and audited without changing the pot or standings.

### BR-12 Notifications
On Finalize, each player receives an email with date, course, tee time, group members, tee box, course handicap and quota (front/back), plus a sign-in link. Emails are sent through an outbox so a failure never blocks finalizing, and the admin sees the send status per player.

### BR-13 Score entry
- A player edits their own card freely until they **Post** (requires all 18 holes). After posting, only the admin can change it.
- The admin can enter a complete paper card after the round for a non-app participant, correct posted scores, and adjust Blue Plate winners, with a reason and before/after audit. These actions are permitted before Closed, including Scoring Closed; changes after Closed require reopening (Q-04, ADR-0010).
- Entry works **offline**. Scores queue on the device and sync when signal returns. If two devices edit the same hole, the server keeps the latest save, records both, and shows a conflict to the admin (Q-04).

### BR-14 Season standings
Cumulative `TotalNet` of all **closed** games in the season (calendar year by default). Columns: rank, player, rounds, total +/−, last week.

---


### BR-15 Course data integrity
- The course used by a game must pass `validate_course` (see `reference/dogfight_rules.py`): 18 holes; par 3–6; Out + In = Total par; each stroke-index row is a 1–18 permutation; every tee's per-hole yardages sum to its Out / In / Total; ratings 55–80; slopes 55–155; a combo tee's yardage on each hole equals one of its parent tees.
- ICC values come from the printed card rev. 4/26: par **36 / 35 / 71**; Blue Plate holes **2, 8, 14 (par 5s, GIR)**, **3, 6, 11, 13 (the par 3s)** and **18 (par 4, longest putt, GIR)**.
- A player on the **Ladies** rating set cannot be assigned a tee without a Ladies rating (Blue, Blue/White).

---

## 5. Functional requirements by page

Screens are illustrated in [`mockups/`](mockups). Mockups show intent and layout only, not pixel specifications.

### 5.1 Home (`/`): all users — mockup `01-home-*.png`
- FR-H1 Current game card for today's or the next scheduled game: name, course, date, first tee, players, groups, pot, paid count and status.
- FR-H2 "My round" card for a signed-in player: tee time, group, tee, CH, quota (F/B), group members and random-pair partner.
- FR-H3 Season standings (BR-14), with the signed-in player highlighted.
- FR-H4 Recent games list (date, pot, winner, winning net) linking to the full results.

### 5.2 Players (`/admin/players`): admin only — mockup `02-players-light.png`
- FR-P1 Master roster: first and last name, GHIN number (optional), Handicap Index, preferred tee, email, active flag.
- FR-P2 Add, edit and deactivate (soft delete; history is kept). Search by name or GHIN number and filter by tee.
- FR-P3 Email is returned by the API **only** to admins.
- FR-P4 Validation: names 1–50 characters; HI between −10.0 and 54.0 (one decimal); valid unique email; tee from the course's tee list.
- FR-P5 (Phase 2) Import or refresh from the USGA GHIN API, shown as disabled with a "Phase 2" label.

### 5.3 Game Setup (`/admin/games/{id}/setup`): admin only — mockup `03-game-setup-light.png`
A five-step wizard: **Details → Players → Foursomes → Awards & Pairs → Finalize**.
- FR-G1 Details: date, course, game type (Dogfight only in v1; the data model supports more), buy-in, quota base, first tee time and interval.
- FR-G2 Players: pick from the roster; week tee defaults to the preferred tee and can be changed per game.
- FR-G3 Foursomes: auto-generate (BR-10), drag and drop (mouse, touch **and keyboard**), add or remove tee times, inline override of tee, CH and quota.
- FR-G4 Awards & Pairs: confirm Blue Plates for this game, then generate random pairs (BR-08).
- FR-G5 Finalize: show a checklist (validation results plus unpaid players warning), then lock and email (BR-11, BR-12).
- FR-G6 Autosave drafts. If two admins edit at once, the app detects the conflict (optimistic concurrency) and prevents silent overwrites.

### 5.4 Course & Awards (`/admin/course`): admin only — mockup `04-course-awards-light.png`
- FR-C1 ICC is seeded from [`reference/icc_course.json`](reference/icc_course.json) (the printed scorecard, rev. 4/26): 18 holes (par, men's and ladies' stroke index, yardage per tee), the 5 single tees (Blue, White, Gold, Silver, Green; active) and 4 combo tees (inactive by default, see Q-11), each with Men and Ladies rating, slope and par 71. Blue and Blue/White have no Ladies rating.
- FR-C1a When the club reissues the card, the admin updates the course (or the JSON is updated and reseeded). Finalized games keep their snapshot (BR-03d).
- FR-C2 Blue Plate templates per course (BR-06) that are copied into each new game and editable per game.
- FR-C3 Game-type settings: buy-in default, quota base, odd-quota rule and tie rule.
- FR-C4 (Phase 2) Import courses from GHIN.

### 5.5 My Scorecard (`/games/{id}/scorecard`): player — mockup `05-scorecard-mobile.png`
- FR-S1 Two views: **hole-by-hole** (large touch targets with +/− steppers, designed for one-handed use on the course) and **full card**, which mirrors the printed ICC card (navy hole band, the player's tee yardage row, Men's/Ladies' Hcp, grey Par band, Out/In/Total). See mockups `05-scorecard-mobile.png` and `08-scorecard-full-light.png`.
- FR-S2 Each entry immediately shows points and a label (for example "Bogey • 1 pt") using BR-01. The server recalculates authoritatively.
- FR-S3 Shows running front/back points vs. quota, To-Quota and Pace.
- FR-S4 Shows group members' scores as read-only (to support a group scorer later; see Q-04).
- FR-S5 Blue Plate claim on eligible holes (BR-06).
- FR-S6 Post round after 18 holes, with a confirmation summary. The card becomes read-only.
- FR-S7 Offline entry with a visible sync status (Saved • Pending • Conflict).
- FR-S8 Post-round entry from a paper card: the full-card view lets a player type all 18 scores quickly.

### 5.6 Leaderboard (`/games/{id}/leaderboard`): all users — mockup `06-leaderboard-*.png`
- FR-L1 TV-style board (BR-05), refreshing at least every 15 seconds and showing when it last updated.
- FR-L2 Pot summary: total pot, paid count, Blue Plate total, overall-winner share and pair share.
- FR-L3 Blue Plate leaders panel (current leader per hole and the time claimed).
- FR-L4 Random pairs panel ranked by combined pace or net.
- FR-L5 Estimated winnings column (provisional until the game is closed).
- FR-L6 Optional large-type "Clubhouse TV" mode for iPad or TV (read-only share link).

### 5.7 Payouts (`/admin/games/{id}/payouts`): admin only — mockup `07-payouts-light.png`
- FR-$1 Buy-in tracker: paid toggle, method (Cash / Venmo / Pro shop / Other) and note per player. Every change is audited.
- FR-$2 Payout calculation broken down line by line (BR-07) with plates awarded vs. unawarded.
- FR-$3 Winners list (individual overall, front pair, back pair, whole-round pair, Blue Plates) with integer-dollar amounts and an unpaid-winnings list; admin marks each award disbursed independently of buy-in status, including after close.
- FR-$4 "Close & publish" (BR-11): results go to history and season standings, and an optional results email goes to players.
- FR-$5 Export results to CSV.

---

## 6. Non-functional requirements

| ID | Area | Requirement |
|---|---|---|
| NFR-01 | Devices | iPhone and Android (latest 2 OS versions), iPad, and the latest Chrome, Edge, Safari and Firefox. Responsive from 360 px to 1920 px wide. |
| NFR-02 | Installable | Progressive Web App: Add to Home Screen, full-screen and app icon. No app-store release in v1. |
| NFR-03 | Offline | Scorecard works with no signal for a full round and syncs automatically. |
| NFR-04 | Performance | Largest Contentful Paint ≤ 2.5 s on mid-range phone over 4G; API p95 ≤ 300 ms; score save ≤ 500 ms (online). |
| NFR-05 | Scale | 96 players, 3 admins and 20 viewers concurrently, with 10× headroom. |
| NFR-06 | Availability | ≥ 99.5% during play windows. The database is backed up with point-in-time restore (minimum 7 days). |
| NFR-07 | Accessibility | WCAG 2.2 AA: contrast, keyboard operation (including drag and drop), screen-reader labels, 44 px touch targets, and support for 200% text size. |
| NFR-08 | Theming | Light and dark mode; follows the OS setting by default with a manual toggle that is remembered. |
| NFR-09 | Security & privacy | See [SECURITY_PLAN.md](SECURITY_PLAN.md). Email addresses are visible to admins only, PII is minimized, and nothing sensitive is logged. |
| NFR-10 | Auditability | Every admin change, score change, plate claim, payment toggle and payout is stored with who, when, before and after. |
| NFR-11 | Maintainability | Domain rules isolated and 100% unit-tested; overall coverage ≥ 85% lines on the back end and ≥ 80% on the front end. |
| NFR-12 | Time | All times shown in the club's time zone (America/Chicago), stored in UTC. |
| NFR-13 | Cost | Runs on free or low-cost Azure tiers. Compute scales to zero outside play windows. |

---

## 7. Data model (logical)

`Course` (id, name, established, address, par out/in/total, source revision) 1—* `Tee` (name, primary/secondary color, sort order, is combo, active) 1—2 `TeeRating` (rating set M/F, course rating, slope, par) • `Course` 1—18 `Hole` (number, par, stroke index men, stroke index ladies) • `Hole` 1—* `HoleYardage` (per tee)
`Player` (first, last, email, ghin, handicap index, preferred tee, rating set M/F, active)
`Game` (date, course, game type, status, buy-in, quota base, odd-quota rule, first tee time, interval, rowversion)
`Game` 1—* `TeeTime` 1—* `GamePlayer` (player, week tee, rating set, HI snapshot, course rating/slope/par snapshot, CH, CH override flag, quota total/front/back snapshot, paid, pay method, posted at)
`GamePlayer` 1—18 `HoleScore` (hole, strokes, points (calculated), entered by, entered at, device id)
`Game` 1—* `BluePlate` (hole, type, GIR required, amount) 1—* `BluePlateClaim` (game player, claimed at, GIR attested, admin confirmed)
`Game` 1—* `RandomPair` (player A, player B, draw id, seed hash)
`Game` 1—1 `PayoutResult` (inputs JSON, outputs JSON, rules version, calculated at, closed by)
`PayoutResult` 1—* `WinningsAward` (winner game-player id, category, integer-dollar amount, disbursed flag, disbursed by/at, rowversion); outstanding awards remain queryable across games independently of `GamePlayer.paid` (buy-in).
`AuditEvent` (actor, action, entity, entity id, before JSON, after JSON, at, correlation id)
`OutboxMessage` (type, payload, status, attempts, last error)

---

## 8. Scope

**In v1 (Release 1):** all of section 5 for one course (ICC) and one game type (Dogfight), plus email notifications, PWA, offline scoring, light and dark mode, and an audit log.

**Phase 2 candidates:** GHIN import (players, handicaps and courses; requires USGA API access), additional game types (Umbrella, Calcutta, Wolf, Skins), push notifications, online payment links (record only, no card storage), multi-club support, season awards and stats.

**Out of scope:** handling money in the app (it only *tracks* payments), native app-store apps, GPS yardages and shot tracking.

---

## 9. Assumptions
1. Gross scores are used and the handicap is applied through the quota only (standard quota-game format).
2. One game per day per course.
3. Players have an email address and a smartphone (or enter scores after the round, or the admin enters them).
4. Course rating, slope, par, stroke index and yardages come from the ICC printed scorecard rev. 4/26 ([reference](reference/ICC_SCORECARD.md)). Recheck against the USGA course database once a year; ratings change after re-rating.
5. Buy-ins are collected outside the app (cash, Venmo or pro shop).

## 10. Constraints
- No USGA GHIN API access today, so all GHIN features sit behind an interface that can be added later.
- Built by one product owner with GitHub Copilot doing most of the coding, so simplicity and strong automated tests beat clever design.

## 11. Decisions and remaining open questions
Q-01 through Q-10 were accepted on 2026-12-08, including follow-up clarifications. ADR-0006 already covers ICC course/brand data; these decisions use ADR-0007 through ADR-0016. Q-11 through Q-13 remain open recommendations.

| ID | Question | Decision / remaining recommendation |
|---|---|---|
| Q-01 | Odd quota allocation? | Default Back; admin Front/Back game toggle, snapshotted at Finalize. [ADR-0007](adr/0007-odd-quota-setting.md) |
| Q-02 | Prize ranking? | Actual individual/pair net for the relevant game category. [ADR-0008](adr/0008-net-prize-ranking.md) |
| Q-03 | Odd-field pair? | Blind donor must be another paid player; blind winning half goes to individual overall winner in each of three pair categories. [ADR-0009](adr/0009-blind-pairs.md) |
| Q-04 | Paper cards and corrections? | Admin enters paper cards, corrects posted scores and plate winners with audit; closed-result changes require reopening. Group scorer remains Phase 2. [ADR-0010](adr/0010-admin-scoring-and-corrections.md) |
| Q-05 | Uncollected winnings? | Owed to named winner until admin marks disbursed, even after close; never rolled into another pot. No-winner plates block settlement. [ADR-0011](adr/0011-unpaid-winnings.md) |
| Q-06 | Money rounding? | Integer dollars only; floor shares and pair halves; all residual dollars to individual overall winner. [ADR-0012](adr/0012-whole-dollar-money.md) |
| Q-07 | Prize ties? | Gross-stroke comparison 18 back through 1; pair gross sums; fully identical cards block settlement for admin resolution. [ADR-0013](adr/0013-reverse-hole-tiebreak.md) |
| Q-08 | Prize categories and pot split? | Four equal main-pot shares: individual overall, pair front, pair back, pair whole round. [ADR-0014](adr/0014-four-prize-shares.md) |
| Q-09 | Unpaid buy-ins? | Visible but prize-ineligible until admin marks paid; both pair members and any blind donor must qualify. [ADR-0015](adr/0015-paid-prize-eligibility.md) |
| Q-10 | Plate confirmation? | Admin confirms or overrides every plate winner, including longest putt. [ADR-0016](adr/0016-admin-plate-confirmation.md) |
| Q-11 | Should the combo tees (Blue/White, White/Gold, Gold/Silver, Silver/Green) be selectable in the weekly game? | Seeded but **inactive**; the admin can switch any on per course |
| Q-12 | Do any women play, and should the Ladies rating set be supported in v1? | Yes: `ratingSet` on the player (default Men). Blue and Blue/White are blocked for Ladies (no rating on the card) |
| Q-13 | May the app use the ICC name and monogram? | Assume yes for the private group; get the club's written OK before wider use and swap in the official vector logo |
