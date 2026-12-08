# ICC brand assets

The monogram and "1973" were traced to vector from a photo of the printed ICC scorecard (see `docs/reference/source/`). They are clean enough for the app, but **ask the club for the official vector logo** before go-live and drop it in with the same file names.

> **Permission:** the ICC name and monogram belong to Inverness Country Club. Get the club's OK (for example from the GM or golf committee) before the app is used outside your group, and don't use the marks on anything sold.

| File | Use |
|---|---|
| `icc-logo.svg` / `.png` | Full mark (monogram + 1973), charcoal with grey keyline, on light backgrounds: sign-in page, About, printed results |
| `icc-logo-white.svg` / `.png` | Full mark in white for navy or dark backgrounds: home hero, splash |
| `icc-monogram.svg` / `.png` | Monogram only, charcoal + keyline |
| `icc-monogram-navy.svg` / `.png` | Monogram in ICC navy, flat: light-mode app bar alternative, emails |
| `icc-monogram-white.svg` | Monogram in white: **app bar** (both themes) |
| `pwa-192.png`, `pwa-512.png` | PWA manifest icons (white monogram on navy, rounded) |
| `pwa-maskable-512.png` | PWA maskable icon (`"purpose": "maskable"`; mark sits inside the safe zone) |
| `apple-touch-icon.png` | iOS home-screen icon (180 × 180) |
| `favicon.ico`, `favicon-64.png` | Browser tab |
| `tokens.css` | Color, type and radius tokens for light and dark mode (Tailwind v4 `@theme`) |

## Usage rules
- Minimum size: monogram 24 px tall in the app bar; full mark 96 px tall.
- Clear space around the mark: at least the width of the monogram's vertical "I" bar.
- Colors: only charcoal + keyline, ICC navy, or white. Never recolor to green or gold, stretch, rotate, add shadows or place on a photo without a navy scrim.
- Dark mode: use the white versions. Don't invert the charcoal file.
- `alt` text: "Inverness Country Club" (decorative copies next to the club name use `alt=""`).

## Wiring (Vite PWA)
1. Copy `pwa-*.png`, `apple-touch-icon.png`, `favicon.ico` and the SVGs to `src/web/public/brand/`.
2. `vite.config.ts` → `VitePWA({ manifest: { name: "Dogfight · Inverness Country Club", short_name: "Dogfight", theme_color: "#1E2A55", background_color: "#1E2A55", icons: [ {src:"/brand/pwa-192.png",sizes:"192x192",type:"image/png"}, {src:"/brand/pwa-512.png",sizes:"512x512",type:"image/png"}, {src:"/brand/pwa-maskable-512.png",sizes:"512x512",type:"image/png",purpose:"maskable"} ] } })`.
3. `index.html` → `<link rel="icon" href="/brand/favicon.ico">`, `<link rel="apple-touch-icon" href="/brand/apple-touch-icon.png">`, `<meta name="theme-color" content="#1E2A55">`.
4. Import the SVGs as React components or `<img>`; never inline them with `dangerouslySetInnerHTML`.
