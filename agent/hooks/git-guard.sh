#!/usr/bin/env bash
# PreToolUse hook for shell commands, shared by Claude Code, Codex and agy:
# git-guard.sh claude|codex|agy
# Codex hooks cannot ask, so for Codex this script only denies; destructive commands
# are prompted by agent/codex-git.rules instead.
set -euo pipefail

agent="$1"
input="$(cat)"
# agy input and output format: ~/.gemini/antigravity-cli/builtin/skills/agy-customizations/docs/hooks.md
cmd="$(jq -r '.tool_input.command // .toolCall.args.CommandLine | if type == "array" then join(" ") else . // "" end' <<<"$input")"
cwd="$(jq -r '.cwd // empty' <<<"$input")"

# Matches `git`, optionally behind rtk, followed by global options such as -C <dir>.
git_re='(^|[;&|(]|[[:space:]])(rtk[[:space:]]+)?git([[:space:]]+-[Cc][[:space:]]+[^[:space:]]+)*[[:space:]]+'

decide() {
  if [[ "$agent" == agy ]]; then
    # agy's "ask" is skipped once the user picks "Always allow"; force_ask always prompts.
    local d="$1"
    [[ "$d" == ask ]] && d=force_ask
    jq -n --arg d "$d" --arg r "$2" '{decision: $d, reason: $r}'
  else
    jq -n --arg d "$1" --arg r "$2" \
      '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: $d, permissionDecisionReason: $r}}'
  fi
  exit 0
}

resolve() {
  local p="${2//[\"\']/}"
  p="${p/#\~/$HOME}"
  if [[ "$p" == /* ]]; then echo "$p"; else echo "$1/$p"; fi
}

if [[ "$cmd" =~ ${git_re}commit([[:space:]]|$) ]]; then
  # Worktree commits look like `cd <dir> && git commit` or `git -C <dir> commit`;
  # the hook's cwd is the session's directory, not the repo being committed to.
  match="${BASH_REMATCH[0]}"
  dir="${cwd:-$PWD}"
  before="${cmd%%"$match"*}"
  cd_re='(^|[;&|(]|[[:space:]])cd[[:space:]]+([^;&|[:space:]]+)'
  while [[ "$before" =~ $cd_re ]]; do
    dir="$(resolve "$dir" "${BASH_REMATCH[2]}")"
    before="${before#*"${BASH_REMATCH[0]}"}"
  done
  c_re='-C[[:space:]]+([^[:space:]]+)'
  while [[ "$match" =~ $c_re ]]; do
    dir="$(resolve "$dir" "${BASH_REMATCH[1]}")"
    match="${match#*"${BASH_REMATCH[0]}"}"
  done
  branch="$(git -C "$dir" branch --show-current 2>/dev/null || true)"
  if [[ "$branch" == main || "$branch" == master ]]; then
    decide deny "Do not commit on $branch; create a branch first."
  fi
fi

[[ "$agent" == codex ]] && exit 0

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
