---
name: handoff
description: Write a structured session handoff to .claude/context-transfers/ so the next Claude Code session can pick up where this one left off. Use when approaching context limits, before restarting a long-running Claude process, switching projects, or whenever the user intentionally hands off context. The skill writes a single markdown file and prints the absolute path back to the user.
---

# Session Handoff

When invoked, write a single markdown file to `<project-root>/.claude/context-transfers/<UTC-timestamp>.md` capturing the handoff. Create the directory (`mkdir -p`) if missing. The UTC timestamp format is `YYYYMMDD-HHMMSS` — sortable and debuggable.

## Discover project root

1. Prefer the directory containing `.git`. Walk up from `cwd` until a `.git` dir is found.
2. If no git root found, fall back to `cwd`.

## File contents (strict section order)

```markdown
# Handoff — <YYYY-MM-DD HH:MM UTC>

## Summary
<1–3 sentences, past tense. Only completed work. No plans here.>

## Key Decisions
- <Decision> — <Why>
- <Decision> — <Why>

## Traps to Avoid
- <Failed approach or mistake> — <Why it failed>

## Working Agreements
- <User preferences, quality gates, tone norms learned this session>

## Relevant Files
- `<path>:<line-range>` — <what matters / what changed>

## Open Work
- <Status descriptor, NOT an instruction>
  e.g. "Migration landed; service restart pending user verification"
  NOT "You must restart the service"

## Prompt for New Chat
<Declarative background paragraph. End verbatim with: "Wait for instructions.">
```

## Strict rules

1. **No duplication** with `CLAUDE.md` or `MEMORY.md`. Handoff is session-specific *state*, not durable facts.
2. **Open Work uses status language**, not imperatives. "X is pending verification" — not "Do X next."
3. **End the Prompt section** with the literal phrase `Wait for instructions.` so the new session does not auto-execute.
4. **After writing**, output ONE line only:
   `Handoff written: <absolute-path>`
   Do NOT echo the handoff content into the chat. Keep tokens in the file, not the conversation.
5. **File naming**: `YYYYMMDD-HHMMSS.md`. Use `date -u +%Y%m%d-%H%M%S` for the timestamp.

## Sibling: reading a handoff on session start

A new session's first action in this project (triggered by the project `CLAUDE.md`) should be:

1. `ls -t .claude/context-transfers/*.md 2>/dev/null | head -1` to find the latest handoff.
2. If one exists, read it and ask the user: "I see a handoff from <timestamp>. Resume that thread, or start fresh?"
3. Only act after the user answers.

Never auto-execute Open Work items — they are status, not instructions.
