User-level rules and settings for coding agents.

### Install

```bash
./install.sh
```

Links:

| File | Target |
|---|---|
| `AGENTS.md` | `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md` and `~/.config/amp/AGENTS.md` |
| `claude-code-only.md` | `~/.claude/claude-code-only.md` |
| `claude-settings.json` | `~/.claude/settings.json` |
| `skills/git-workflow/` | `~/.claude/skills/git-workflow` and `~/.codex/skills/git-workflow` |
| `hooks/git-guard.sh` | `~/.claude/hooks/git-guard.sh` and `~/.codex/hooks/git-guard.sh` |
| `codex-git.rules` | `~/.codex/rules/git.rules` |

Then the script runs `rtk init -g --codex` to generate `~/.codex/RTK.md` and the Codex hook. rtk must already be installed by `brew/install.sh`. The Claude Code rtk hook is already in `claude-settings.json`. Last, it adds the git guard to `~/.codex/hooks.json`. Trust it once with `/hooks` in Codex.

### Git guard

Rules that a script can check are enforced here, not written in `AGENTS.md`.

| Command | Claude Code | Codex |
|---|---|---|
| `git commit` on main/master | `git-guard.sh` denies | `git-guard.sh` denies |
| `reset --hard`, `clean`, force push, `checkout --` / `checkout .`, `restore` | `git-guard.sh` asks | `codex-git.rules` prompts |

- Codex hooks cannot ask, so Codex prompts through rules instead. Codex rules match by prefix, so `git push origin --force` and `git -C <dir> ...` get through.
- Claude Code checks permission rules against the command after hooks rewrite it, and rtk rewrites `git` to `rtk git`. That is why the guard is a hook, not a `permissions.ask` rule.
- The main/master check follows `cd <dir>` and `git -C <dir>` in the command, because worktree commits run from the session's directory. A directory written with a shell variable (`cd $WT`) is not expanded, so that commit is not checked.
- Test a rules file with `codex execpolicy check --rules codex-git.rules git reset --hard`.

### Notes

- `AGENTS.md` is shared by Claude Code, Codex and Amp. Claude Code does not read a user-level `AGENTS.md`, so it is linked as `~/.claude/CLAUDE.md`. Amp reads both `~/.config/amp/AGENTS.md` and `~/.config/AGENTS.md`, so only the first is linked; a file at the second path would load the rules twice. Rules for Claude Code only go in `claude-code-only.md`, which `AGENTS.md` imports with `@~/...`. Codex does not expand `@` imports.
- Claude Code writes `/config` changes into `claude-settings.json` through the link, so commit them like any other change.
- This repo is public. Never put API keys in `claude-settings.json`.
- `~/.codex/config.toml` is not tracked because it contains secrets.
- Plugins listed in `claude-settings.json` may need `/plugin install` on a new machine (unverified).
