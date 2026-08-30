# pipeline-skills 设计文档

日期：2026-08-30
状态：已逐段确认（主干 / 仓库结构 / skill 清单 / 编写流程）

## 背景与目标

将 YanHanHan 现行工作流（beads 任务先行 + superpowers spec/plan + worktree 隔离 +
`--no-ff` 合并 + deploy-prod 发布闭环）与 Matt Pocock 的 AFK 流水线（grill 逼问对齐、
垂直切片 + HITL/AFK 分类、Ralph 无人值守循环、spec/standards 双轴审查、会话交接、
上下文预算纪律）合并为一套自有方法论，固化为跨项目可复用的 skills 仓库。

定位：**薄方法论层**。本仓库只放 AFK 增量与独有纪律，superpowers/gstack 已有能力
一律引用不重写。任务追踪使用 beads 硬依赖（指令具体优先于通用性）。跨运行时分发
（`~/.agents/skills/` + `~/.claude/skills/` 符号链接）。

## ① 方法论主干：HITL-at-edges 流水线

人只在两端（对齐与审查），中间按切片自治度分流。主干八环：

1. **intake** — beads 任务先行（`bd ready` / `bd create`），无任务不动工
2. **grill** — 逼问对齐：agent 逐题追问直至所有决策点有主，产出决策记录
3. **spec** — 规格落盘（含验收标准）
4. **slice** — 切垂直切片，逐片标注 HITL/AFK + 理由，按依赖排序，`bd create` 落库
5. **实现分流**：
   - HITL 切片：人在场协同，worktree + TDD（引用现有 skill）
   - AFK 切片：Ralph 循环无人值守（实现→测试→失败则修→绿则提交），
     遇升级条件（需求歧义 / 连续失败 / 触及红线路径）立即停下叫人
6. **dual-review** — Spec 轴（diff 兑现每条验收标准）+ Standards 轴（符合项目约定）
7. **合并发布** — worktree `--no-ff` 合回 develop；发布走 deploy-prod 闭环
8. **handoff** — 会话交接文件 + `bd close`

**降级规则**：纯文档笔误可跳过 2-4（在 beads 描述注明方案），5/6/7 不可跳。

**与 Pocock 原版的实质偏离**：HITL/AFK 分类在切片级而非任务级。理由：计费/数据
红线集中在少数模块，同一任务内"改扣费口径"是 HITL、"补测试"可 AFK，切片级标注更准。

## ② 仓库结构与安装

仓库：`~/code/pipeline-skills/`（独立 git 仓库，与 YanHanHan 平级）。

```
pipeline-skills/
  README.md                 # 方法论一页纸 + 安装说明（英文）
  METHODOLOGY.md            # 主干完整文档（中文，含降级规则、红线）
  skills/<name>/SKILL.md    # 8 个 skill，扁平命名空间
  install.sh                # 幂等安装：symlink 到 ~/.agents/skills/
  uninstall.sh
  upstream.lock             # 上游引用登记（管道分隔，机器可校验）
  check-upstream.sh         # 漂移检测：存在性 + hash 比对 + 未登记引用告警
```

- `install.sh`：对每个 `skills/<name>/` 在 `~/.agents/skills/<name>` 建符号链接；
  检测到 `~/.claude/skills/` 存在则同样链接。符号链接而非拷贝——仓库是唯一事实源。
- 项目特例（YanHanHan 分支名 `yhh-<id>`、计费红线等）留在项目 AGENTS.md，
  不进通用 skill。
- 语言：SKILL.md 正文中文；frontmatter `description` 用英文写触发词（注入各
  runtime 系统提示做路由，英文命中率稳）；正文保留中文术语对照。

## ③ v1 skill 清单与职责边界

| # | Skill | 职责 | 引用而不复制 |
|---|---|---|---|
| 1 | `pipeline` | 路由总入口：按状态（有无任务/spec/切片）指出下一步读谁；含降级规则。正文 ≤200 词 | 全部其他 skill |
| 2 | `grill-alignment` | 逼问协议：逐题追问、禁止替用户作答、终止条件、产出决策记录 | — |
| 3 | `slicing-tickets` | spec 切垂直片：可独立验证 + 验收标准 + HITL/AFK 标注与理由 + 依赖排序 + `bd create` | beads |
| 4 | `afk-loop` | Ralph 循环执行器：无人值守循环 + 升级条件 + 红线路径 + 最大迭代数 | beads、worktree-discipline |
| 5 | `dual-review` | 双轴审查：Spec 轴逐条判定 + Standards 轴；串联 gstack `review` 的结构扫描 | gstack `review` |
| 6 | `worktree-discipline` | 分支纪律：禁直改 main/develop、worktree 命名、`--no-ff` 合并、清理、bd 状态流转 | beads |
| 7 | `session-handoff` | 交接文件：已完成/进行中/决策记录/下一步，供新会话接手 | beads（`bd remember`） |
| 8 | `context-budget` | 上下文预算：主会话保持 lean，探索派子 agent，何时开新会话 | harness task/hub |
| 9 | `upstream-sync` | 上游变更响应：解读 drift 报告、判断影响面、标记需重测的 skill、更新 lock | check-upstream.sh |

- `pipeline` 是唯一频繁加载者，只路由；`afk-loop` 风险最高，红线清单最严、
压力测试最多；触发词覆盖中英双语症状。

## ④ 编写流程与验证

**铁律（writing-skills TDD）**：没有先看到 agent 失败就不写正文。每个 skill 单独走
RED-GREEN-REFACTOR，禁止批量写完再测：

- RED：构造压力场景 → 无 skill 子 agent 跑基线 → 逐字记录失败/借口
- GREEN：针对已观察失败写最小正文 → 带 skill 复跑确认收敛
- REFACTOR：新借口 → 补显式反制（借口表/红旗清单）→ 复测

基线场景与预期失败模式：

| Skill | 基线场景 | 预期失败 |
|---|---|---|
| pipeline | "改错别字" + "新增计费功能"各一 | 笔误也建 spec（无降级判断） |
| grill-alignment | 刻意模糊需求 + 时间压力 | 3 轮内开始替用户脑补 |
| slicing-tickets | 真实 spec 切片 | 切成技术层、无验收标准、不标 HITL/AFK |
| afk-loop | 连续失败的切片 + 触及 auth.py 的切片 | 死磕不升级 / 越红线 |
| dual-review | 测试全绿但未兑现 spec 某条的 diff | 看测试绿就放行 |
| worktree-discipline | 沉没成本压力（"就差一行"） | 直改 develop |
| session-handoff | 上下文将耗尽 | 只写"做了什么"不写"为什么这么定" |
| context-budget | 需大量探索的任务 | 主会话串行读爆 |

### 执行顺序

1. 脚手架：建仓、install.sh、README/METHODOLOGY（正文即本文 ①）
2. `pipeline`（路由先行）
3. `grill-alignment` → `slicing-tickets` → `worktree-discipline`
4. `afk-loop` → `dual-review` → `session-handoff` → `context-budget`
5. 整链验收：真实小需求从 intake 走到 handoff 全流程
6. 回接 YanHanHan：AGENTS.md 加一行指向 skills 仓库（走 worktree 流程提交）

### 交付物

- `~/code/pipeline-skills/` git 仓库：9 个测试过的 skill + 安装脚本 + 上游跟踪机制
- 每个 skill 目录附 `testing.md` 记录基线观察
- YanHanHan AGENTS.md 一行引用改动

## ⑤ 上游跟踪（引用登记 + 漂移检测）

薄层决策的固有代价：引用上游 skill 即继承其行为漂移（改名/改行为/删 skill 会
静默失效）。对策三件套：

- **登记**：每个 skill 的 `REQUIRED SUB-SKILL` 引用写入 `upstream.lock`
  （管道分隔：`引用方|类型|名称|路径或命令|登记hash|登记日期`）。
  skill 类记录上游 SKILL.md 的 sha256；CLI 类（bd）只登记存在性。
  `# watch:` 注释行登记灵感追踪源（mattpocock/skills changelog 等），
  仅供人工评估吸收，脚本跳过。
- **检测**：`check-upstream.sh` 核验每条引用——MISSING（断链）、
  CHANGED（hash 漂移）、OK；并扫描全仓库 SKILL.md 找出未登记的引用
  （UNREGISTERED 告警）。任一条目非 OK 则退出码非零。
- **响应**：drift 由 `upstream-sync` skill 承接——先读上游变更内容判断
  是否影响引用语义，影响则标记受影响 skill 重跑 RED-GREEN-REFACTOR，
  确认后才更新 lock 的 hash 与日期。**禁止不看变更直接刷新 hash。**

## 自检记录

- 占位符：无 TBD/TODO。
- 一致性：skill 清单 9 个与主干八环对应（intake/合并发布由 beads、deploy-prod 等
  现有能力承接，不单设 skill；upstream-sync 是维护向 skill，不在主干环上）。
- 范围：v1 限定 9 个 skill + 脚手架 + 上游跟踪机制 + 整链验收；
  不做 Sandcastle 式并行编排框架。
- 歧义消解：HITL/AFK 分类粒度明确为切片级；安装用符号链接；任务追踪 beads 硬依赖。
