---
agent: agent
description: Red step. Write failing tests for a story's acceptance criteria
---
For story **${input:storyId:US-1.1}** in #file:docs/BACKLOG.md:
- Write tests only (no production code), following #file:.github/instructions/testing.instructions.md.
- One or more tests per Given/When/Then, plus edge cases, authorization cases (for endpoints) and golden vectors (for domain rules).
- Run the tests and show they fail **for the expected reason** (missing behavior, not compile noise. Add minimal stubs if needed so the tests compile).
