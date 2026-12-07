# GolfApp Copilot guidance

These files adapt public Copilot guidance to GolfApp. No external repository
history, application code, dependencies, hooks, or executable tools were merged.

## Files and usage

| File | Purpose |
| --- | --- |
| [Project instructions](copilot-instructions.md) | GolfApp context, existing engineering rules, safety boundaries, and validation |
| [Python instructions](instructions/python.instructions.md) | Python 3.12/FastAPI guidance scoped to `**/*.py` |
| [Feature review prompt](prompts/review-feature.prompt.md) | Read-only review of a feature specification or implementation |

The existing [agent workflow](../Agents.md) remains in place. Other pre-existing
instruction, prompt, and agent placeholders were not populated or replaced.
The declared stack is Python/FastAPI, TypeScript/React, and Azure/Bicep, but
application code, build targets, and test infrastructure are not yet present.
No FY27 reporting, Dataverse, or pipeline financial rules apply to this guidance.

Open the **GolfApp folder itself** as the VS Code workspace so that its nested
`.github` customizations can be discovered. Run **Chat: Open Customizations**,
confirm the instructions are listed, and start a new chat. Discovery is not
proof that the model follows every instruction; verify behavior on a small task.

For Local-harness sessions supporting prompt files, select `/review-feature`
and provide a specification or diff. The current [VS Code prompt documentation]
[prompts] limits `.prompt.md` execution to Local-harness sessions and recommends
skills for new Copilot-harness workflows. Local is scheduled for removal in
February 2027. In another harness, explicitly attach the review prompt as
context and request its checklist rather than assuming slash-command discovery.

Instructions do not enforce security controls or replace tests and code review.

## Sources and licensing

Adapted from [GitHub Awesome Copilot's generic code review instructions][source]
at revision `8d5f0a6ce22af2bf95525d1a547fc59793f5cf9e`. The adaptation retains
evidence-based findings, explicit error handling, and boundary-case testing,
while removing generic examples and unrelated prescriptive refactors.

The upstream MIT notice is retained in
[LICENSE-awesome-copilot.txt](LICENSE-awesome-copilot.txt). It covers the
adapted guidance, not a change to the application's licensing.

Official documentation consulted as format references, not copied:

- [VS Code custom instructions][instructions]
- [VS Code prompt files][prompts]
- [AGENTS.md][agents]

No separate `AGENTS.md` was imported because GolfApp already has `Agents.md`.
Review upstream changes manually for scope, license, and compatibility before
adopting them; do not automatically synchronize remote instructions.

[source]: https://github.com/github/awesome-copilot/blob/8d5f0a6ce22af2bf95525d1a547fc59793f5cf9e/instructions/code-review-generic.instructions.md
[instructions]: https://code.visualstudio.com/docs/agent-customization/custom-instructions
[prompts]: https://code.visualstudio.com/docs/agent-customization/prompt-files
[agents]: https://agents.md/
