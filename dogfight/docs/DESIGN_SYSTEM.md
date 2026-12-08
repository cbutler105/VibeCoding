# Dogfight — Design System (ICC edition)

**Direction:** the app should feel like the **Inverness Country Club scorecard** brought to a phone: ICC navy bands, crisp white card stock, thin charcoal grid lines, a grey Par band, a classic serif for the club voice, and the ICC monogram. Modern golf-event software informs the *interaction* patterns (live leaderboard, big touch steppers). Nothing is copied from Golf Genius or USGA.

- **Brand assets and tokens:** [`../assets/brand/`](../assets/brand/README.md) (logo SVG/PNG, PWA icons, favicon, `tokens.css`).
- **Course data:** [`reference/ICC_SCORECARD.md`](reference/ICC_SCORECARD.md).
- **Mockups:** [`mockups/`](mockups). Every page has a light version; Home and Leaderboard also have dark versions; `05` shows a light phone and a dark phone; `08` is the full ICC-style card on desktop/iPad.

## What we took from the printed card
| Card element | App treatment |
|---|---|
| Navy rounded band with white hole numbers | App bar, table headers and the full-card hole band (`--icc-navy`, radius 18 px on bands) |
| Monogram + "1973" | White monogram in the app bar; full mark on sign-in, splash and printed results |
| Thin black grid on white stock | Scorecard cells with 1 px `--grid` lines on `--surface` |
| Grey **Par** row | `--icc-par-band` behind the Par row (36 / 35 / 71) |
| Old-style serif, small-caps headings ("USGA Course & Slope Ratings") | EB Garamond (`--font-club`) for titles, club name and `.club-label` small caps |
| Tee rows in card order | Tee chips and pickers always in card order: Blue, Blue/White, White, White/Gold, Gold, Gold/Silver, Silver, Silver/Green, Green |
| Men's / Ladies' Hcp rows | Shown under the tee row according to the player's rating set |
| "Signed / Attested / Date" footer | "Post round" (player) and "Attest" (group member or admin) actions on the full card |

## Color tokens
| Token | Light | Dark | Use |
|---|---|---|---|
| `--icc-navy` | #1E2A55 | #1E2A55 | Brand bands, app bar (light), primary buttons (light) |
| `--bg` | #F7F6F2 (card stock) | #0C1122 | Page background |
| `--surface` / `--surface-2` | #FFFFFF / #F3F4F6 | #141B31 / #1A2340 | Cards / table headers, inputs |
| `--border` / `--grid` | #DADDE3 / #3A3F4F | #2A3556 / #3B4770 | Dividers / scorecard cell lines |
| `--text` / `--muted` | #161B2E / #5A6275 | #E9ECF5 / #9AA4C0 | Body / secondary text |
| `--nav` | #1E2A55 | #0A0F1F | App bar |
| `--primary` | #1E2A55 | #9DB0E8 | Primary buttons, active tab |
| `--icc-par-band` | #D9DBDF | #262F4D | Par row band |
| `--accent` / `--positive` | #1F7A4D | #46C486 | Success, + scores |
| `--negative` | #B42318 | #FF7A6E | − scores |
| `--gold` | #85670E | #E2BE57 | Money, Blue Plates, admin badge |
| `--icc-charcoal` / `--icc-keyline` | #2B2D36 / #A3A6AE | — | Logo only |

Tee chips: Blue #1F4FA8 • White #FFFFFF (grey outline) • Gold #C9A227 • Silver #A8ADB5 • Green #2E7D4F. Combo tees use a **split dot** (left half = longer tee). **Always show the tee name** next to the color.

## Typography
- **UI and all numbers:** Inter (`--font-ui`), with `tabular-nums lining-nums` on every score column.
- **Club voice:** EB Garamond 500/600 (`--font-club`) for page titles, "Inverness Country Club", scorecard band numerals and small-caps labels. Both fonts are open source (OFL) and self-hosted with Fontsource (no third-party font CDN, so the CSP stays tight).
- Sizes: Display 30/36 • H1 24/32 • H2 18/26 • Body 14–16/22 • Caption 11–12. Never use thin weights under 14 px for scores (outdoor glare).

## Score language
- Signed numbers: `+5`, `−2`, `E` (true minus sign).
- Card marks: circle = under par, square = double bogey or worse, plus the points value under each score.
- Leaderboard pace badge: green positive, red negative, grey E. `T` for ties.

## Components (shadcn/ui based)
`ClubMark` (white / navy / full) • App bar • Bottom tab bar (mobile) • Card • Data table (navy header band, zebra rows) • **FullCard** (ICC card grid) • **HoleStepper** (+/−, 44×44 px minimum) • **TeeChip** (single or split) • Pill / badge • Toggle • Drawer • Wizard stepper • Toast • Banner • Empty state • Skeletons • Sync status (Saved / Pending / Conflict).

## Layout
- Mobile first from 360 px: single column, bottom navigation, thumb-reachable primary action. The full card scrolls horizontally on phones with the label column pinned; front and back nines stack on screens under 400 px.
- iPad: two columns; the full card fits without scrolling in landscape.
- Desktop: 1280–1440 px content width, 12-column grid, admin pages use table + drawer.
- Spacing 4 px based (4, 8, 12, 16, 24, 32, 40). Radius 8 px controls, 12 px cards, 18 px brand bands.

## Logo usage
See [`assets/brand/README.md`](../assets/brand/README.md): minimum sizes, clear space, allowed colors (charcoal + keyline, navy, white), white versions in dark mode, `alt="Inverness Country Club"`. Get the club's permission before wider use (PRD Q-13).

## Accessibility
WCAG 2.2 AA in both themes (white on ICC navy is 13.8:1; every text token pair is at least 4.5:1); visible 2 px focus ring (`--focus`); `prefers-reduced-motion` respected; `aria-label` on icon buttons; keyboard drag and drop announced through a live region; color never the only signal (tee names, score marks plus points).
