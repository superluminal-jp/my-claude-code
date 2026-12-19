# Delegating to subagents

Claude Code's subagent documentation is the authority on what a subagent is and how one is configured. The points below are how to use them well.

- Ask for evidence in the answer, not conclusions alone: each command with its exit code and the verbatim text of any failure, each finding with `path:line`.
- Use the least that does the job: the built-in search agent for a search, a cheaper model for mechanical work such as running checks, a read-only agent for a review.
- For a review, hand over the files and the question, not your own conclusion; an agent given a hypothesis tends to confirm it.
- Give two subagents different files to write, and do not redo delegated work yourself while it runs.
- Treat a report as claims. Check what a decision depends on before relying on it; whether the work is complete is judged here, not by the subagent.
