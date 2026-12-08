---
agent: ask
description: Produce an implementation plan for one backlog story before any code is written
---
Plan story **${input:storyId:US-1.1}** from #file:docs/BACKLOG.md, using #file:docs/PRD.md and #file:docs/ARCHITECTURE.md.

Return:
1. A restatement of the story and acceptance criteria, citing the BR / FR IDs.
2. **Ambiguities or conflicts** between the PRD, the reference rules and the code. List them and stop if any would change behavior.
3. The test list (one per acceptance criterion, plus edge cases and authorization cases), with file paths.
4. Files to create or modify, in order.
5. Risks (security, concurrency, offline, accessibility) and how each is handled.
6. Estimated diff size. If over about 400 lines, propose how to split the story.
Do not write code yet.
