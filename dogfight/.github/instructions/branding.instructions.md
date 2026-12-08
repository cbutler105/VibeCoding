---
applyTo: "src/web/**"
---
# ICC brand and scorecard look
- Brand assets live in `assets/brand/` (copied to `src/web/public/brand/`). Never redraw, recolor or inline the monogram SVG with `dangerouslySetInnerHTML`; use `<ClubMark variant="white|navy|full" />`.
- Colors come only from `tokens.css` (`--icc-navy`, `--icc-par-band`, `--grid`, semantic tokens). No hex values in components.
- Type: `--font-ui` (Inter) for UI text and all scores; `--font-club` (EB Garamond) only for page titles, the club name, scorecard band headings and small-caps section labels (`.club-label`). Scores always use `.tabular`.
- **Full-card scorecard** (`features/scorecard/FullCard.tsx`) mirrors the printed ICC card, top to bottom: navy rounded band with hole numbers 1–9 / Out and 10–18 / In / Total (white serif numerals) → the player's tee row (yardages) → Men's Hcp (or Ladies' Hcp for the Ladies rating set) → the player's score row → points row → grey **Par** band (36 / 35 / 71) → navy footer band. Thin `--grid` cell lines. See mockup `docs/mockups/08-scorecard-full-light.png`.
- Score marks on the card: circle = under par, square = double bogey or worse (BR-01). Always also show the points value (color is never the only signal).
- Tee chips: single color dot + name; combo tees are a split dot (left = longer tee, right = shorter) + name, for example "White/Gold".
- Every course value shown (par, yardage, stroke index, rating, slope) comes from the API, which reads the seeded course. Never hard-code ICC numbers in the front end.
- Dark mode uses the white logo variants and the dark tokens. Run axe in both themes.
