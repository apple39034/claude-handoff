# claude-handoff

A tiny, cross-platform (macOS + Linux) handoff system for [Claude Code](https://docs.claude.com/en/docs/claude-code) sessions.

When you reach a context limit, restart a long-running process, or just want to pause work cleanly, you invoke `/handoff`. Claude writes a structured markdown file under `.claude/context-transfers/`. The next session, on start, discovers that file via a hook in your project `CLAUDE.md` and asks whether to resume — so context survives process boundaries instead of being rebuilt from `git log` every time.

## Why

Most "continuity" tricks for Claude Code either (a) stuff everything into `CLAUDE.md` and bloat every prompt, or (b) rely on the model re-deriving context from the repo every session. Neither captures *why* you chose an approach, *what* you already tried, or *where* the half-finished work actually lives.

`claude-handoff` gives you a 7-section format (Summary / Key Decisions / Traps to Avoid / Working Agreements / Relevant Files / Open Work / Prompt for New Chat) that:

- Separates **durable facts** (stay in `CLAUDE.md` / memory) from **session state** (goes in the handoff).
- Uses **status language** in *Open Work* — "migration pending user verification", not "restart the service" — so the next session doesn't blindly execute stale instructions.
- Ends the handoff's prompt with `Wait for instructions.` verbatim, preventing auto-execution.

## What it installs

- `~/.claude/skills/handoff/SKILL.md` — user-level skill. Makes `/handoff` available in every Claude Code session on this machine.
- (optional, per-project) A "check for handoff" section appended to your project's `CLAUDE.md`, plus a `.claude/context-transfers/` directory.

## Install

**User-level skill only** (most common):

```bash
curl -fsSL https://raw.githubusercontent.com/apple39034/claude-handoff/main/install.sh | bash
```

**Skill + wire up the current project:**

```bash
curl -fsSL https://raw.githubusercontent.com/apple39034/claude-handoff/main/install.sh | bash -s -- --both
```

**Only enable in the current project** (skill already installed):

```bash
curl -fsSL https://raw.githubusercontent.com/apple39034/claude-handoff/main/install.sh | bash -s -- --project
```

Or, if you don't love piping curl into bash:

```bash
git clone https://github.com/apple39034/claude-handoff.git
cd claude-handoff
./install.sh --both
```

All flags: `./install.sh --help`.

## Usage

### End a session cleanly
Inside Claude Code, type:

```
/handoff
```

The skill writes `<project>/.claude/context-transfers/YYYYMMDD-HHMMSS.md` and prints the absolute path. That's it.

### Start a new session
If your project `CLAUDE.md` contains the snippet this installer appends (look for `BEGIN claude-handoff`), Claude will check for the most recent handoff on startup, read it, and ask whether to resume. You stay in control of whether to act.

## The handoff format

```markdown
# Handoff — YYYY-MM-DD HH:MM UTC

## Summary
1–3 sentences, past tense. Completed work only.

## Key Decisions
- <decision> — <why>

## Traps to Avoid
- <failed approach> — <why it failed>

## Working Agreements
- <preferences, quality gates, tone norms learned>

## Relevant Files
- `<path>:<line-range>` — <what changed / what matters>

## Open Work
- <status descriptor, not an imperative>

## Prompt for New Chat
<declarative paragraph>
Wait for instructions.
```

## Compatibility

Requires `bash`, `curl`, `mkdir`, `grep` — shipped by default on both macOS and modern Linux distros. No compiled dependencies, no Node/Python.

## Uninstall

```bash
rm -rf ~/.claude/skills/handoff
```

For per-project cleanup, delete the `<!-- BEGIN claude-handoff --> … <!-- END claude-handoff -->` block from `CLAUDE.md` and (optionally) `rm -rf .claude/context-transfers`.

## License

MIT — see [LICENSE](LICENSE).
