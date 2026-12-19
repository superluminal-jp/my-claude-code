# Delegating to subagents

Claude Code's subagent documentation is the authority on what a subagent is and how one is configured. The points below are how to use them well.

- Choose the model for each delegation: pass `model` on the Agent call, or set it in the agent's definition, to the lightest model that is enough for the task, because a subagent given no model runs on the session's model, which is more than most delegated work needs. `haiku` for a simple task with one right result (running checks, fetching a page and quoting it, a search, a repeated edit); `sonnet` for a lighter, well-scoped task that needs some judgment (a routine implementation, a summary across files); the session's own model, by leaving `model` out, only for complex work that needs its reasoning (a design decision, the review of a risky change, an open investigation). Claude Code's documentation gives how a subagent's model is decided ("Choose a model") and this matching of model to task ("Choose the right model").
- Ask for evidence in the answer, not conclusions alone: each command with its exit code and the verbatim text of any failure, each finding with `path:line`.
- Use the least agent that does the job: the built-in search agent for a search, a read-only agent for a review.
- For a review, hand over the files and the question, not your own conclusion; an agent given a hypothesis tends to confirm it.
- Give two subagents different files to write, and do not redo delegated work yourself while it runs.
- Treat a report as claims. Check what a decision depends on before relying on it; whether the work is complete is judged here, not by the subagent.
