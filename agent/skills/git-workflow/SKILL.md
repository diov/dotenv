---
name: git-workflow
description: 用户的 Git 工作流规则。在提交、开分支或 worktree、合并、改写历史、推送、删除分支或 worktree 之前读取；任务收尾清理时也读取。
---

# Git 工作流

用户级 `AGENTS.md` 的「Git」一节只留了随时生效的几条，其余在这里。项目级 `AGENTS.md` 有不同规定时以项目级为准。

## 分支与 worktree

- 默认在主目录开分支，做完切回原分支。主目录有未提交的改动、但和这次要改的文件不重叠时，带着它们切分支（`git switch` 会保留），提交时只 add 自己改的文件。
- 很少并行开发，worktree 只在两种情况下开：用户说明有别的 session 正在同一个仓库干活；或者切分支会和未提交的改动冲突。
- 在一个项目里第一次开 worktree 前，先查有哪些不进 git 的必需文件（数据、密钥、`local.properties`），在项目级 `AGENTS.md` 里写明怎么带过去。

## 提交

- 按 scope 拆原子 commit，一个 commit 一个意图；文档/schema 变更与实现分开提交。
- 开发分支上照常这样提交，不为 log 整洁提前合并；重流程合并时才压成一个（见「合并」）。
- 不改 `.gitignore` 的跟踪策略（如 `task_plan.md` 是故意跟踪的）。

## 合并

- 合并方式（squash / fast-forward）由项目级 `AGENTS.md` 声明；没声明时先问用户，问完写进项目级 `AGENTS.md`。
- 轻流程：给出 diff 摘要，确认后按项目的合并方式直接合并；代码审查只在用户要求时做。
- 重流程：合并回 main 前按用户级 `AGENTS.md`「审查与验收 agent」做验收、判断是否要做代码审查，必须修的和验收失败的修完再合并。fast-forward 合并的项目，合并前在分支上把整个分支压成一个 commit（`git reset --soft $(git merge-base <main> HEAD)` 后重新提交，message 汇总各 commit 标题），再 `git merge --ff-only`。
- 改写已推送的历史、或从历史里删除内容时，先给出 commit 列表等用户确认。

## 收尾

任务结束时删掉自己开的 worktree 和临时文件，停掉自己起的后台进程。确需保留的，在最后的回复里写出路径和原因。

已合并的分支连同它的 worktree 直接删，本地和远程都删，不用问。"已合并"的判定：

- fast-forward 合并的项目：`git fetch` 后分支最新 commit 是 `origin/<main>` 的祖先。
- 其他项目以 GitHub 为准：分支对应的 PR 状态是 merged，且分支最新 commit 等于该 PR 合并时的 head commit 或其祖先，或与之 `git diff` 为空。squash 合并后 git 自己认不出，`branch -d` 会拒绝，比对过才用 `-D`。

不满足上述条件的（没有 PR、PR 未合并、分支在 PR 合并后还有新 commit），先打 `archive/<分支名>` tag，再问用户删不删。
