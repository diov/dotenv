User-level rules and settings for coding agents.

### Install

```bash
./install.sh
```

Links:

| File | Target |
|---|---|
| `AGENTS.md` | `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, `~/.config/amp/AGENTS.md` and `~/.gemini/AGENTS.md` |
| `claude-settings.json` | `~/.claude/settings.json` |
| `skills/git-workflow/` | `~/.agents/skills/git-workflow` (see [Skills](#skills)) |
| `hooks/git-guard.sh` | `~/.claude/hooks/git-guard.sh`, `~/.codex/hooks/git-guard.sh` and `~/.gemini/config/hooks/git-guard.sh` |
| `agy-hooks.json` | `~/.gemini/config/hooks.json` |
| `codex-git.rules` | `~/.codex/rules/git.rules` |
| `bin/agent-run` | `~/.local/bin/agent-run` (see [Reviewer agents](#reviewer-agents)) |
| ChatGPT.app's `Contents/Resources/codex-cli/bin/codex` | `~/.local/bin/codex`. Without the app the link dangles and `codex` is command not found. |

Then the script adds the git guard to `~/.codex/hooks.json`, creating the file if needed. Trust it once with `/hooks` in Codex.

### Skills

Every skill lives once in `~/.agents/skills`, and each agent reads it from there:

| Agent | How |
|---|---|
| Codex | Reads `~/.agents/skills` natively. `~/.codex/skills` keeps only Codex's own `.system/`. |
| Amp | Reads `~/.agents/skills` natively (see `amp.skills.disableGlobalAgentsSkills` in `amp --help`). |
| agy | `~/.gemini/config/skills` is a link to `~/.agents/skills`. |
| Claude Code | Does not read `~/.agents/skills`. `install.sh` links each skill into `~/.claude/skills/` and removes dangling links there. The directory itself is not linked because the Claude app keeps Claude-only skills in `~/.claude/skills/synced/`. |

Install new skills into `~/.agents/skills` only, then rerun `install.sh` so Claude Code sees them:

- [skills CLI](https://github.com/vercel-labs/skills): `npx skills add <repo> -g -a codex`. Its lock file `~/.agents/.skill-lock.json` drives `npx skills update -g`.
- Android CLI: `android skills add <id> --agent=common`. Without `--agent` it writes a copy into every agent directory it detects.

If an installer still writes a real copy into `~/.claude/skills`, `install.sh` moves it to `<name>.backup` before linking. Delete that backup, or Claude Code loads the skill twice.

### Git guard

Rules that a script can check are enforced here, not written in `AGENTS.md`.

| Command | Claude Code, agy | Codex |
|---|---|---|
| `git commit` on main/master | `git-guard.sh` denies | `git-guard.sh` denies |
| `reset --hard`, `clean`, force push, `checkout --` / `checkout .`, `restore` | `git-guard.sh` asks | `codex-git.rules` prompts |

- Codex hooks cannot ask, so Codex prompts through rules instead. Codex rules match by prefix, so `git push origin --force` and `git -C <dir> ...` get through.
- The guard is a hook, not `permissions.ask` rules, because the main/master check needs the current branch, and one script keeps the rules shared with agy. Prefix rules also miss forms like `git -C <dir> push --force`.
- The main/master check follows `cd <dir>` and `git -C <dir>` in the command, because worktree commits run from the session's directory. A directory written with a shell variable (`cd $WT`) is not expanded, so that commit is not checked.
- Test a rules file with `codex execpolicy check --rules codex-git.rules git reset --hard`.

### Reviewer agents

`AGENTS.md` names no agent. Whichever agent the session runs in is the lead; it starts reviewers with `agent-run <agent> <role> <out-file> <inputs...>`, which holds every agent-specific flag. Role prompts live in `review-prompts/`. Adding an agent means a new branch in `agent-run`'s `run()`, not a rule change.

| Agent | `plan-review` (read-only) | `verify`, `code-review` (may run the project) |
|---|---|---|
| `claude` | `--permission-mode plan` | `--permission-mode auto` |
| `codex` | `-s read-only` | `-s workspace-write` |
| `agy` | refused | `--mode auto` |

- `code-review` may run the project because a finding counts only with a quoted rule or a reproduction it actually ran.
- agy cannot be a read-only reviewer: in agy 1.5.20, `--mode plan -p` denies every shell command (so no `git diff` or code search) and writes its answer to its own plan file instead of stdout (tested 2026-11-30).
- Headless codex cannot get approval to leave its sandbox, which blocks listening on ports, the network and a default Chromium launch. `agent-run` appends `review-prompts/codex-sandbox.md` to codex's `verify` and `code-review` prompts: it says how to view pages without a server (`--single-process` Chromium, `context.route` onto a static build) and that sandbox failures are not findings. claude and agy have no such sandbox, so they do not get it (tested with `codex sandbox -P :workspace`, codex-cli 0.177.4, Playwright 1.61.1, 2026-12-14).
- The prompts tell the reviewer not to edit the repo; `agent-run` compares `git status` before and after and warns when the working tree changed.

### Notes

- `AGENTS.md` is shared by Claude Code, Codex, Amp and agy. Claude Code does not read a user-level `AGENTS.md`, so it is linked as `~/.claude/CLAUDE.md`. Amp reads both `~/.config/amp/AGENTS.md` and `~/.config/AGENTS.md`, so only the first is linked; a file at the second path would load the rules twice. Codex does not expand `@` imports, so `AGENTS.md` holds no rule that only works through one.
- agy reads global rules from `~/.gemini/AGENTS.md`, `~/.gemini/GEMINI.md` and the same names under `~/.gemini/config/`, so only the first is linked. agy does not expand `@` imports either.
- Claude Code writes `/config` changes into `claude-settings.json` through the link, and agy writes `/hooks` changes into `agy-hooks.json` the same way, so commit them like any other change.
- This repo is public. Never put API keys in `claude-settings.json`.
- `~/.codex/config.toml` is not tracked because it contains secrets.
- Plugins listed in `claude-settings.json` may need `/plugin install` on a new machine (unverified).
