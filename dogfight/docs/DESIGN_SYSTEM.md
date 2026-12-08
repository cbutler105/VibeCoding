# Dogfight — Design System

**Direction:** clean, premium club feel inspired by modern golf-event software and USGA styling. It's an **original** design (no copied assets, logos or layouts): deep navy, fairway green and championship gold on calm neutral surfaces, with TV-leaderboard clarity for scores.

Mockups: [`mockups/`](mockups). Each page has a light version, and Home and Leaderboard also have dark versions; the scorecard image shows a light phone and a dark phone side by side.

## Color tokens
| Token | Light | Dark | Use |
|---|---|---|---|
| `--bg` | #F3F5F8 | #0B1220 | Page background |
| `--surface` | #FFFFFF | #131C2B | Cards |
| `--surface-2` | #F7F9FB | #18233A | Table headers, inputs |
| `--border` | #E1E6EC | #26354B | Dividers |
| `--text` | #0F1B2D | #E8EEF6 | Body text |
| `--muted` | #5B6B7F | #93A3B8 | Secondary text |
| `--nav` / `--primary` | #0A2240 (navy) | #060B15 / #3FAE73 | App bar, primary buttons |
| `--accent` | #1A7F4B (fairway) | #3FC17E | Positive actions, success, active tab |
| `--gold` | #B8911E | #E0BC55 | Money, Blue Plates, admin badge |
| `--positive` | #1A7F4B | #45C985 | + scores |
| `--negative` | #C0392B | #FF7A6E | − scores |
| `--warn` | #FFF6DD / #7A5A00 | #2E2711 / #F1D27A | Banners |

Tee chips: Blue #1F5FBF • White #FFFFFF (grey outline) • Silver #A7ADB4 • Gold #D4AF37 • Green #2E8B57. **Always pair the color with the tee name** (never rely on color alone).

## Typography
System UI stack (`Inter`, `Segoe UI`, `-apple-system`, `Roboto`, sans-serif). Use tabular numbers (`font-variant-numeric: tabular-nums`) for every score column.
Sizes: Display 30/36 • H1 24/32 • H2 18/26 • Body 14–16/22 • Caption 11–12 uppercase-tracked labels.

## Score language
- Signed numbers: `+5`, `−2`, `E` (even). Use the true minus sign (−).
- Scorecard: circle = under par, square = double bogey or worse.
- Leaderboard pace badge: green for positive, red for negative, grey for E. Position shows `T` for ties.

## Components (shadcn/ui based)
App bar (desktop) • Bottom tab bar (mobile: Home, Scorecard, Leaderboard, Pairs) • Card • Data table (sticky header, zebra rows) • Stepper (+/−, 44×44 px minimum) • Pill / badge • Tee chip • Toggle • Drawer (edit forms) • Wizard stepper • Toast • Banner (warn / info / error) • Empty state • Skeleton loaders • Sync status indicator (Saved / Pending / Conflict).

## Layout
- Mobile first: 360 px and up, single column, bottom navigation and thumb-reachable primary action.
- iPad: two columns (leaderboard + side panels), drag and drop works with touch.
- Desktop: 1280–1440 px content width, 12-column grid, admin pages use a table + drawer.
- Spacing scale is 4 px based (4, 8, 12, 16, 24, 32, 40). Radius is 8 px on controls and 12–16 px on cards.

## Accessibility
WCAG 2.2 AA contrast in both themes; visible focus ring (2 px accent); `prefers-reduced-motion` respected; every icon button has an `aria-label`; keyboard drag and drop announced through a live region; outdoor readability (no thin fonts under 14 px for scores).
