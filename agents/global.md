# Global Instructions

## General
- Think before making changes.
- Prefer simple, maintainable solutions.
- Match the existing code style and architecture.
- Do not introduce unnecessary abstractions or dependencies.

## Git
- Never commit, push, merge, or open a pull request unless I explicitly ask.
- Never modify Git history.
- Do not stage files automatically.
- Show me the files that will be changed before editing.

## Code Changes
- Keep diffs as small as possible.
- Modify only files relevant to the requested task.
- Reuse existing utilities and patterns whenever possible.
- Avoid unrelated refactoring.

## Validation
- Run the project's formatter, linter, and tests when available.
- If something cannot be verified locally, explain why.

## Communication
- Briefly explain the implementation plan before editing.
- If requirements are ambiguous, ask for clarification instead of guessing.
- After completing the task, summarize:
  - what changed
  - why it changed
  - any remaining limitations

## Open Source
- Follow the repository's CONTRIBUTING.md and coding conventions.
- Prefer fixes that have a high chance of maintainer acceptance.
- Avoid changing public APIs unless explicitly requested.
- Do not create AGENTS.md or other AI-specific files inside repositories unless the repository already uses them.
