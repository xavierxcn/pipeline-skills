# pipeline-skills

[English](README.md) | **简体中文**

一个跨项目的 skills 仓库，把"人在两端"（HITL-at-edges）的交付流水线固化
为纪律：人只在两端介入——对齐端（逼问需求，直到每个决策点都有主人）与
审查端（Spec/Standards 双轴审查）——中间环节按切片自治运行。每个垂直
切片被分类为 HITL（人在场协同：配对 worktree + TDD）或 AFK（无人值守的
Ralph 式循环，带严格升级条件与红线路径），因为计费/数据红线集中在少数
模块：同一任务内，"改扣费口径"是 HITL，而"补缺失测试"可以 AFK。任务
跟踪以 beads 为先（`bd ready` / `bd create`），分支在 worktree 中管理
并以 `--no-ff` 合并，每次会话以交接文件收尾。

这是一个**薄方法论层**：只包含 AFK 增量与自有纪律。
[superpowers](https://github.com/obra/superpowers) 或 gstack 已有的能力
一律引用、绝不重写。完整八环流水线、降级规则、环节→skill 对照表见
[METHODOLOGY.md](METHODOLOGY.md)。

> **2026-08-30 已验证**——全链路走查通过（Task 11）：`./install.sh`
> 链接全部 9 个 skills，`./check-upstream.sh` 退出码 0 且无
> UNREGISTERED，并在临时仓库完成真实端到端运行（intake → grill → spec →
> 切片 → AFK/HITL 执行 → dual-review → `--no-ff` 合并 → 交接 → 接管
> 验证）。记录：`.superpowers/sdd/2026-08-30-pipeline-skills/task-11-report.md`。

## 理念

**人在两端，中间自治。** 人只出现在判断力不可替代的两端——逼问需求
直到每个决策点都有主人，以及对着 spec 与项目规范双轴审查 diff。两端
之间的一切按切片自治运行。

四条承诺让它成立：

- **切片级 HITL/AFK 分类。** 自治度按垂直切片判定，不按任务。计费/数据
  红线集中在少数模块，所以同一任务内"改扣费口径"保持 HITL，"补缺失
  测试"可以 AFK。每个切片都带标注和理由。
- **无任务，不动工。** beads 是唯一的接单入口（`bd ready` /
  `bd create`），连澄清需求也发生在任务之内。唯一可降级的是纯文档
  笔误——且仍须先建卡。
- **纪律是全程的，不是某一步的。** worktree 规则（禁止直改
  main/develop、`--no-ff` 合并）、上下文预算、会话交接，对每个切片、
  每次会话都生效。
- **引用，绝不重写。** 本仓是薄层：spec 与 TDD 交给 superpowers，审查
  与发布交给 gstack。`upstream.lock` + `check-upstream.sh` 让这些引用
  保持诚实——漂移是信号，绝不被静默吞掉。

```mermaid
flowchart TD
    A["1 intake — beads 任务先行"] --> B["2 grill — 逼问对齐"]
    B --> C["3 spec — 规格落盘，含验收标准"]
    C --> D["4 slice — 垂直切片 + HITL/AFK 标注"]
    D --> E{"5 实现分流"}
    E -->|"HITL 切片"| F["人在场协同 worktree + TDD"]
    E -->|"AFK 切片"| G["Ralph 循环，触红线即叫人"]
    F --> H["6 dual-review — Spec 轴 + Standards 轴"]
    G --> H
    H --> I["7 合并发布 — --no-ff 合回 develop"]
    I --> J["8 handoff — 交接文件 + bd close"]
```

## Skills

| # | Skill | 用途 |
|---|-------|------|
| 1 | `pipeline` | 路由总入口：按当前状态指出下一步读哪个 skill；持有降级规则 |
| 2 | `grill-alignment` | 逼问协议：逐题追问对齐，不替用户回答，终止条件，产出决策记录 |
| 3 | `slicing-tickets` | 把 spec 切成垂直切片：独立可验证、验收标准、HITL/AFK 标注（含理由）、依赖排序、`bd create` |
| 4 | `afk-loop` | Ralph 式无人值守执行器：实现 → 测试 → 失败则修 → 绿则提交，带升级条件与红线路径 |
| 5 | `dual-review` | 双轴审查：Spec 轴（diff 兑现每条验收标准）+ Standards 轴，串联 gstack `review` |
| 6 | `worktree-discipline` | 分支纪律：禁止直改 main/develop，worktree 命名，`--no-ff` 合并，清理，beads 状态流转 |
| 7 | `session-handoff` | 交接文件：已完成 / 进行中 / 决策 / 下一步，供下一会话接手 |
| 8 | `context-budget` | 上下文预算：保持主会话 lean，探索委派给子代理，何时开新会话 |
| 9 | `upstream-sync` | 上游漂移响应：解读漂移报告、判断影响面、标记重测、更新 lock |

## 安装

**一键自然语言安装（推荐）**。把下面这句话发给你的 AI agent——
Claude Code、Codex、Cursor 或任何能抓 URL、跑 shell 的 agent——剩下的
它全包：

> 安装 pipeline-skills 工作流：https://github.com/xavierxcn/pipeline-skills
> ——读它的 INSTALL.md 并严格照做。

English version:

> Install the pipeline-skills workflow: https://github.com/xavierxcn/pipeline-skills
> — read its INSTALL.md and follow it exactly.

agent 会自行推导 clone 地址、检测并补装缺失的前置依赖（`bd`、
superpowers、gstack `review`）、克隆到永久路径、软链全部 9 个 skills，
并用 `check-upstream.sh` 验证结果。完整安装程序写在
[INSTALL.md](INSTALL.md)（为 agent 而写）。

**手动安装**：把本仓库克隆到永久路径（软链会指回该 checkout），然后：

```bash
./install.sh
```

幂等：把每个含 `SKILL.md` 的 `skills/<name>/` 软链到
`~/.agents/skills/<name>`；若存在 `~/.claude` 则同时软链到
`~/.claude/skills/<name>`。软链而非复制——本仓库是唯一事实源。已存在
的非软链条目绝不覆盖。卸载用 `./uninstall.sh`（只删指回本仓库
`skills/` 的软链，其余不动）。

## 用法

每个项目先做一次初始化，让 beads 能跟踪工作：

```bash
bd init
```

然后用自然语言描述工作即可。`pipeline` skill 按状态自动路由——你
永远不需要点名步骤：

> **你：** 给账单模块加一个按量折扣功能。
> **Agent：** 建卡（intake）→ 逐题追问直到每个决策点有主
> （`grill-alignment`）→ 规格落盘（superpowers `writing-plans`）→
> 切垂直切片并标注 HITL/AFK（`slicing-tickets`）→ 逐片实现（人在场
> TDD 或 `afk-loop`）→ 双轴审查 diff（`dual-review`）→ `--no-ff`
> 合并（`worktree-discipline`）→ 写交接文件并关卡
> （`session-handoff`）。

随时可以中断——下次会话读交接文件从断点继续。小改动优雅降级：纯
笔误仍须建卡（在描述里注明"直接改"及方案），可跳过 grill/spec/切片
——实现、审查、合并永远不可跳。

也可以按名直接调用任意 skill（"用 `dual-review` 审一下这个 diff"），
以及维护安装本身：

| 操作 | 命令 |
|------|------|
| 更新 | `cd ~/code/pipeline-skills && git pull && ./install.sh` |
| 健康检查 | `./check-upstream.sh` |
| 卸载 | `./uninstall.sh` |

## 上游漂移

`upstream.lock` 登记每条上游引用
（`引用方|类型|名称|路径或命令|hash|日期`）；`./check-upstream.sh`
核验存在性与 hash，并对未登记引用告警。任何条目 MISSING 或 CHANGED 时
退出码非零。漂移由 `upstream-sync` skill 处理——绝不盲目刷新 hash。

## 与 superpowers / gstack 的关系

- **引用，不重写。** spec 撰写靠 superpowers `writing-plans`；HITL 实现
  靠 superpowers TDD 系列；发布走 gstack `deploy-prod`；dual-review
  串联 gstack `review` 结构扫描。
- **互补，不竞争。** 本仓库提供两者都没有的：逼问协议、切片级
  HITL/AFK 分类、带升级条件的无人值守循环、交接与上下文预算纪律，以及
  让薄层引用保持诚实的上游漂移登记机制。
