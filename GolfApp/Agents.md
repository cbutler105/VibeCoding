1. Read docs/specs/<feature>.md and ARCHITECTURE.md.
2. Produce a plan (files, tests, risks). Stop for approval.
3. Write failing tests → implement → run full test + lint + security suite.
4. Self-review the diff against security.instructions.md.
5. Update docs/CHANGELOG; open PR using the template.
Never: disable tests, weaken auth, add dependencies without justification, push to main.