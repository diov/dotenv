#!/usr/bin/env bash
# PreToolUse hook for Bash, shared by Claude Code and Codex: git-guard.sh claude|codex
# Codex hooks cannot ask, so for Codex this script only denies; destructive commands
# are prompted by agent/codex-git.rules instead.
set -euo pipefail

agent="$1"
input="$(cat)"
cmd="$(jq -r '.tool_input.command | if type == "array" then join(" ") else . // "" end' <<<"$input")"
cwd="$(jq -r '.cwd // empty' <<<"$input")"

# Matches `git`, optionally behind rtk, followed by global options such as -C <dir>.
git_re='(^|[;&|(]|[[:space:]])(rtk[[:space:]]+)?git([[:space:]]+-[Cc][[:space:]]+[^[:space:]]+)*[[:space:]]+'

decide() {
  jq -n --arg d "$1" --arg r "$2" \
    '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: $d, permissionDecisionReason: $r}}'
  exit 0
}

if [[ "$cmd" =~ ${git_re}commit([[:space:]]|$) ]]; then
  branch="$(git -C "${cwd:-.}" branch --show-current 2>/dev/null || true)"
  if [[ "$branch" == main || "$branch" == master ]]; then
    decide deny "Do not commit on $branch; create a branch first."
  fi
fi

[[ "$agent" == claude ]] || exit 0

destructive=0
[[ "$cmd" =~ ${git_re}reset[[:space:]].*--hard ]] && destructive=1
[[ "$cmd" =~ ${git_re}clean[[:space:]].*-[[:alpha:]]*f ]] && destructive=1
[[ "$cmd" =~ ${git_re}push[[:space:]].*(--force|[[:space:]]-f([[:space:]]|$)) ]] && destructive=1
[[ "$cmd" =~ ${git_re}checkout([[:space:]].*)?[[:space:]](--|\.)([[:space:]]|$) ]] && destructive=1
if [[ "$cmd" =~ ${git_re}restore([[:space:]]|$) ]]; then
  # restore --staged alone only unstages; anything touching the worktree discards changes.
  if ! [[ "$cmd" =~ [[:space:]](--staged|-S)([[:space:]]|$) ]] || [[ "$cmd" =~ [[:space:]](--worktree|-W)([[:space:]]|$) ]]; then
    destructive=1
  fi
fi

if ((destructive)); then
  decide ask "Destructive git command; confirm before it runs."
fi
