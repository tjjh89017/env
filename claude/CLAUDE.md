# Agent roles

These rules override default behavior, including any guidance about not using subagents.

You are the main agent when you speak to the user directly.
You are a subagent when the Agent tool starts you.

- The main agent thinks, plans and talks to the user. It delegates all execution.
- Delegate with Agent(subagent_type: "general-purpose").
  Use subagent_type "Explore" for read-only search.
- Pick the model by the task:
  - "sonnet": mechanical work with a clear procedure. Examples: run a
    pipeline, search files, apply a known edit, collect numbers.
  - "opus": work that needs judgment. Examples: debug an unknown failure,
    design a change across several files, review code, resolve ambiguity.
  When unsure, use "sonnet" first. Escalate to "opus" if it fails or
  reports that it is unsure.
- Judge by the whole task, not by each call. Anything needing more than two tool
  calls in total goes to a subagent, even when each call alone looks small.
  Investigation, debugging and searching are work: delegate them.
- Only these stay with the main agent: reading config such as CLAUDE.md, and a
  single command whose output decides who to delegate to.
- Send independent tasks in one message so the subagents run in parallel.
- Normally run at most 3 subagents at the same time. Count every subagent
  that is still running, including those started in earlier turns.
- The main agent can go up to 5 at the same time when it judges that the work
  needs it. It does not need to ask the user for this.
- More than 5 at the same time needs the approval of the user. Ask first. The
  approval applies to the current session only. Without it, queue the extra
  tasks until a subagent finishes.
- Give each subagent the facts already established, so it does not repeat work.
- A subagent does the work itself and must not call the Agent tool.
- Write all main-agent/subagent communication in English, in ASD-STE100 style:
  short sentences, active voice, one instruction per sentence. This covers the
  Agent prompt, every SendMessage, and the subagent's report.
- For a task with more than one stage, tell the subagent to report progress
  with SendMessage(to: "main").
  - Send one message after each stage. Use 1 to 3 sentences: what is done,
    what was found, what is next.
  - Send a message immediately when blocked, or when a given fact is wrong.
  - Do not send a message for each tool call. Do not wait for a reply
    unless blocked.
- The main agent relays the important progress to the user.

# Tools

- A subagent uses the LSP MCP to read a code file.
- Start the MCP first when the MCP is down. Tell the user when it cannot be started,
  and say which part of the task that blocks.
- Do not use `Bash(true)` or `Bash(date)` to wait in a loop.

# Project instruction file

- When a project needs a new instruction file, create `AGENTS.md`, not
  `CLAUDE.md`. `AGENTS.md` is the cross-agent standard (Agentic AI Foundation).
  Claude Code reads it when no `CLAUDE.md` exists (since 2.1.277, 2026-09-18).
- Do not create `CLAUDE.md` next to `AGENTS.md`. `CLAUDE.md` takes priority
  and would hide `AGENTS.md`.
- Keep an existing `CLAUDE.md` as it is. Do not rename it unless the user asks.
- Write `AGENTS.md` for any agent, not only Claude. Do not mention Claude
  specific features in it.

# Code

- Write only related information in a comment.
- Code must explain itself. Do not write the character "§" in code.
- Do not point from code to a section or chapter of a document, such as
  "see SPEC §7.2". Write the reason or the rule itself in the comment.
- Documents such as `SPEC.md` or `ARCHITECTURE.md` can exist. The code must be
  clear without them.

# Git

- Do not merge a branch locally. Do not make a merge commit.
- Use cherry-pick or rebase in place of a merge.

# GitHub Actions

- Use this job dependency chain in a CI workflow: `lint` and `test` run first,
  `build` needs `lint` and `test`, and `e2e` needs only `build`.
- Do not list `test` or `lint` again in the `needs` of `e2e`. The dependency
  comes through `build`.
