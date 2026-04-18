#!/usr/bin/env bash
# claude-handoff installer — cross-platform (macOS + Linux)
# Repo: https://github.com/apple39034/claude-handoff

set -euo pipefail

REPO_RAW_DEFAULT="https://raw.githubusercontent.com/apple39034/claude-handoff/main"
REPO_RAW="${CLAUDE_HANDOFF_REPO_RAW:-$REPO_RAW_DEFAULT}"

MODE="user"            # user | project | both
PROJECT_DIR=""         # for --project mode; default = pwd
FORCE=0                # reinstall even if already present

print_help() {
  cat <<EOF
claude-handoff installer

USAGE
  install.sh [--user|--project|--both] [--project-dir PATH] [--force]

MODES (default: --user)
  --user         Install the handoff skill at ~/.claude/skills/handoff/
                 (makes the /handoff slash command available in every project)
  --project      Scaffold the CURRENT directory (or --project-dir PATH):
                   - append the "check for handoff" snippet to CLAUDE.md
                     (creates CLAUDE.md if missing; idempotent — no-op if already present)
                   - mkdir -p .claude/context-transfers
  --both         Do both

OPTIONS
  --project-dir PATH  Target directory for --project (default: cwd)
  --force             Overwrite SKILL.md even if it already exists
  -h, --help          Show this help

ENV
  CLAUDE_HANDOFF_REPO_RAW   Override the raw-content URL (for forks / testing)

EXAMPLES
  # Install the skill user-wide:
  curl -fsSL https://raw.githubusercontent.com/apple39034/claude-handoff/main/install.sh | bash

  # Install the skill AND enable handoffs in the current project:
  curl -fsSL https://raw.githubusercontent.com/apple39034/claude-handoff/main/install.sh | bash -s -- --both

  # Only wire up a project directory (assumes skill already installed):
  curl -fsSL https://raw.githubusercontent.com/apple39034/claude-handoff/main/install.sh | bash -s -- --project
EOF
}

# ── arg parsing ───────────────────────────────────────────────────────────────
while [[ $# -gt 0 ]]; do
  case "$1" in
    --user)        MODE="user"; shift ;;
    --project)     MODE="project"; shift ;;
    --both)        MODE="both"; shift ;;
    --project-dir) PROJECT_DIR="$2"; shift 2 ;;
    --force)       FORCE=1; shift ;;
    -h|--help)     print_help; exit 0 ;;
    *)             echo "unknown option: $1" >&2; print_help >&2; exit 2 ;;
  esac
done

# ── sanity checks ─────────────────────────────────────────────────────────────
for cmd in curl mkdir grep; do
  command -v "$cmd" >/dev/null 2>&1 || { echo "missing required command: $cmd" >&2; exit 1; }
done

# ── locate source files ───────────────────────────────────────────────────────
# If the script lives next to skills/ and templates/ (i.e. we're running from a
# git clone of the repo), use those; otherwise fetch from $REPO_RAW.
SCRIPT_DIR=""
if [[ -n "${BASH_SOURCE[0]:-}" && -f "${BASH_SOURCE[0]}" ]]; then
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi
USE_LOCAL=0
if [[ -n "$SCRIPT_DIR" && -f "$SCRIPT_DIR/skills/handoff/SKILL.md" && -f "$SCRIPT_DIR/templates/CLAUDE.md.snippet" ]]; then
  USE_LOCAL=1
fi

fetch() {
  # fetch <relative-path> <destination>
  local rel="$1" dest="$2"
  if [[ "$USE_LOCAL" -eq 1 ]]; then
    cp "$SCRIPT_DIR/$rel" "$dest"
  else
    curl -fsSL "$REPO_RAW/$rel" -o "$dest"
  fi
}

# ── user-level install ────────────────────────────────────────────────────────
install_user() {
  local target_dir="$HOME/.claude/skills/handoff"
  local target_file="$target_dir/SKILL.md"
  mkdir -p "$target_dir"
  if [[ -f "$target_file" && "$FORCE" -eq 0 ]]; then
    echo "skill already installed at $target_file (use --force to overwrite)"
  else
    fetch "skills/handoff/SKILL.md" "$target_file"
    echo "✓ installed skill → $target_file"
  fi
}

# ── project-level install ─────────────────────────────────────────────────────
install_project() {
  local dir="${PROJECT_DIR:-$PWD}"
  [[ -d "$dir" ]] || { echo "project dir not found: $dir" >&2; exit 1; }

  local claudemd="$dir/CLAUDE.md"
  local ctx_dir="$dir/.claude/context-transfers"
  local snippet_tmp
  snippet_tmp="$(mktemp)"
  fetch "templates/CLAUDE.md.snippet" "$snippet_tmp"

  mkdir -p "$ctx_dir"
  echo "✓ ensured $ctx_dir"

  if [[ -f "$claudemd" ]]; then
    if grep -q "BEGIN claude-handoff" "$claudemd"; then
      echo "• CLAUDE.md already contains claude-handoff section — leaving it alone"
    else
      printf '\n' >> "$claudemd"
      cat "$snippet_tmp" >> "$claudemd"
      echo "✓ appended handoff section to $claudemd"
    fi
  else
    cp "$snippet_tmp" "$claudemd"
    echo "✓ created $claudemd with handoff section"
  fi
  rm -f "$snippet_tmp"
}

case "$MODE" in
  user)    install_user ;;
  project) install_project ;;
  both)    install_user; install_project ;;
esac

echo
echo "done. next step: inside a Claude Code session, type /handoff when you want to end a session"
