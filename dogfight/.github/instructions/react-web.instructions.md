---
applyTo: "src/web/**"
---
# React PWA
- TypeScript strict, no `any`, no `@ts-ignore`. API calls only through the generated client and TanStack Query hooks.
- Mobile first. Touch targets are at least 44×44 px. Primary actions are reachable by thumb on phones.
- Use design tokens from `assets/brand/tokens.css` (documented in `docs/DESIGN_SYSTEM.md`). Never hard-code colors. Every screen must work in light **and** dark mode. Follow `branding.instructions.md` for the ICC logo, fonts and the full-card scorecard.
- Accessibility: semantic HTML, labels on every input, `aria-label` on icon buttons, visible focus, keyboard-operable drag and drop (dnd-kit keyboard sensor), and color never as the only signal (tee chips show the name).
- Scores display with tabular numbers and the signed format `+5 / −2 / E`.
- Offline: score edits go to the Dexie queue first and then sync. Show sync status (Saved / Pending / Conflict).
- Never use `dangerouslySetInnerHTML`, and never store tokens in localStorage.
- Tests: Vitest + Testing Library + MSW for components and hooks. Add or extend a Playwright journey for each story with UI.
