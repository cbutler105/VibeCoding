---
agent: agent
description: Green and refactor steps. Implement a story until its tests pass, then clean up
---
Implement story **${input:storyId:US-1.1}** from #file:docs/BACKLOG.md.
1. Make the existing failing tests pass with the simplest correct code. Follow all `.github/instructions/*` files.
2. Run `make test` and `make lint`. Fix until green. Never skip or weaken tests.
3. Refactor for clarity with tests still green.
4. Update docs if behavior or decisions changed (PRD / ADR / README).
5. Summarize: what changed, which test proves each acceptance criterion, and anything left open.
