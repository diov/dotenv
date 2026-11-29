#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")/.." && pwd)/common.sh"

link "$DOTENV/agent/AGENTS.md" "$HOME/.claude/CLAUDE.md"
link "$DOTENV/agent/AGENTS.md" "$HOME/.codex/AGENTS.md"
link "$DOTENV/agent/AGENTS.md" "$HOME/.config/amp/AGENTS.md"
link "$DOTENV/agent/claude-code-only.md" "$HOME/.claude/claude-code-only.md"
link "$DOTENV/agent/claude-settings.json" "$HOME/.claude/settings.json"
link "$DOTENV/agent/skills/git-workflow" "$HOME/.claude/skills/git-workflow"
link "$DOTENV/agent/skills/git-workflow" "$HOME/.codex/skills/git-workflow"
link "$DOTENV/agent/hooks/git-guard.sh" "$HOME/.claude/hooks/git-guard.sh"
link "$DOTENV/agent/hooks/git-guard.sh" "$HOME/.codex/hooks/git-guard.sh"
link "$DOTENV/agent/codex-git.rules" "$HOME/.codex/rules/git.rules"

if ! command -v rtk >/dev/null; then
  echo "error: rtk not found, run brew/install.sh first" >&2
  exit 1
fi
# The Claude Code rtk hook already lives in claude-settings.json; only Codex needs init.
rtk init -g --codex

# rtk owns ~/.codex/hooks.json, so merge the guard into it instead of linking.
guard="$HOME/.codex/hooks/git-guard.sh codex"
hooks="$HOME/.codex/hooks.json"
if ! jq -e --arg c "$guard" '[.. | .command? // empty] | index($c)' "$hooks" >/dev/null; then
  jq --arg c "$guard" '.hooks.PreToolUse += [{matcher: "Bash", hooks: [{type: "command", command: $c}]}]' \
    "$hooks" >"$hooks.tmp" && mv "$hooks.tmp" "$hooks"
  echo "codex hook added: $guard (trust it once with /hooks in Codex)"
fi
