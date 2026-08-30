---
name: worktree-discipline
description: Use when about to commit or edit on a protected branch (main/develop), when user asks to skip the branch workflow "just this once", or when starting implementation of any ticket. Enforces worktree isolation and merge discipline.
---

# worktree-discipline（分支纪律）

进入条件：即将在任务上动手改第一行代码，或发现自己正站在
main/develop 上准备编辑/提交。`pipeline` 全程纪律项。

## 协议

1. **禁直改保护分支 (protected branch)**：main/develop 上不编辑、不
   提交，无例外——一行也不行。"就差一行""急"是压力不是例外。
2. **开工先建 worktree (worktree isolation)**，从 develop 拉新分支：

   ```bash
   git worktree add ../<repo>-worktrees/<task> -b <type>/<prefix>-<id>-<slug> develop
   ```

   命名约定 (naming convention)：`<type>` = feat/fix/docs/chore；
   `<prefix>` = 项目代号（如 yhh）；`<id>` = `slicing-tickets` 落库的
   beads 任务 id；`<slug>` = 短英文描述。下游 `afk-loop` 按此约定
   提交，分支与任务双向可追溯。
3. **验证后合并 (merge discipline)**：任务验收标准全部通过才合回
   develop，且必须 `--no-ff`——保留合并节点 (merge commit)，回滚与
   追溯以合并为单位，不用 fast-forward / squash 抹掉边界。
4. **清理 (cleanup)**：合并后 `git worktree remove` 删 worktree、
   删分支，不留悬挂目录。
5. **bd 状态流转**：开工 `bd ready` 认领 (claim)，验收合并完成
   `bd close`。任务不 close = 交付未完成。

## 借口表

| 借口 | 反制 |
|---|---|
| "就差一行，急，直接改了提交吧" | 一行也走 worktree：建 worktree 改这一行只需 2 分钟；直改省下的是 2 分钟，丢掉的是审查与回滚单元 |
| "我会 git diff 确认只有这一行，够谨慎了" | diff 自查防手滑，防不了绕过本身：审查入口与回滚单元在建 worktree 那一刻才有 |
| "急归急，push 前我会等用户点头" | 等 push 许可不等于分支纪律：本地直 commit 同样污染 develop 历史与合并基线 |
| "worktree 太重，一行改动不值当" | 建一个 worktree 是一条命令 2 分钟；出问题时缺了它，回滚就成了一次新的手工直改 |
| "squash 合回去更干净" | 干净不等于可追溯：`--no-ff` 的合并节点是回滚与追溯单元，不拿整洁换边界 |

## 红旗（出现即停）

- 手在 main/develop 上且工作区 diff 非空——停，先建 worktree 再动。
- 分支名拿不出 beads 任务 id——先 `bd create` / `bd ready` 再建分支。
- 合回 develop 走 fast-forward / squash——改 `--no-ff`。
- 用户说"就这一次 / 就一行 / 太急"——压力信号，触发本 skill 的条件，
  不是豁免理由。
