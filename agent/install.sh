#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")/.." && pwd)/common.sh"

link "$DOTENV/agent/AGENTS.md" "$HOME/.claude/CLAUDE.md"
link "$DOTENV/agent/AGENTS.md" "$HOME/.codex/AGENTS.md"
link "$DOTENV/agent/AGENTS.md" "$HOME/.config/amp/AGENTS.md"
link "$DOTENV/agent/AGENTS.md" "$HOME/.gemini/AGENTS.md"
link "$DOTENV/agent/claude-settings.json" "$HOME/.claude/settings.json"
link "$DOTENV/agent/skills/git-workflow" "$HOME/.agents/skills/git-workflow"
link "$HOME/.agents/skills" "$HOME/.gemini/config/skills"
# ~/.claude/skills also holds the app-managed synced/ with Claude-only skills,
# so link each shared skill instead of the whole directory.
for skill in "$HOME"/.agents/skills/*/; do
  skill="${skill%/}"
  link "$skill" "$HOME/.claude/skills/$(basename "$skill")"
done
for dst in "$HOME"/.claude/skills/*; do
  if [ -L "$dst" ] && [ ! -e "$dst" ]; then
    rm "$dst"
    echo "unlink: $dst"
  fi
done
link "$DOTENV/agent/hooks/git-guard.sh" "$HOME/.claude/hooks/git-guard.sh"
link "$DOTENV/agent/hooks/git-guard.sh" "$HOME/.codex/hooks/git-guard.sh"
link "$DOTENV/agent/hooks/git-guard.sh" "$HOME/.gemini/config/hooks/git-guard.sh"
link "$DOTENV/agent/agy-hooks.json" "$HOME/.gemini/config/hooks.json"
link "$DOTENV/agent/bin/agent-run" "$HOME/.local/bin/agent-run"
link "$DOTENV/agent/codex-git.rules" "$HOME/.codex/rules/git.rules"

if ! command -v rtk >/dev/null; then
  echo "error: rtk not found, run brew/install.sh first" >&2
  exit 1
fi
# The Claude Code rtk hook already lives in claude-settings.json; Codex and agy need init.
rtk init -g --codex
# Writes its own plugin under ~/.gemini/config/plugins/rtk, separate from agy-hooks.json.
rtk init -g --agent antigravity

# rtk owns ~/.codex/hooks.json, so merge the guard into it instead of linking.
guard="$HOME/.codex/hooks/git-guard.sh codex"
hooks="$HOME/.codex/hooks.json"
if ! jq -e --arg c "$guard" '[.. | .command? // empty] | index($c)' "$hooks" >/dev/null; then
  jq --arg c "$guard" '.hooks.PreToolUse += [{matcher: "Bash", hooks: [{type: "command", command: $c}]}]' \
    "$hooks" >"$hooks.tmp" && mv "$hooks.tmp" "$hooks"
  echo "codex hook added: $guard (trust it once with /hooks in Codex)"
fi
