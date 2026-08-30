# pipeline-skills 实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 把已确认的 HITL-at-edges 方法论固化为 `~/code/pipeline-skills/` 仓库：8 个经基线测试的 skill + 安装脚本 + 方法论文档，跨 runtime 可安装。

**Architecture:** 薄方法论层——本仓库只写 AFK 增量与独有纪律，superpowers/gstack 能力一律 `**REQUIRED SUB-SKILL**` 引用。每个 skill 按 writing-skills 铁律走 RED（无 skill 基线观察）→ GREEN（最小正文）→ REFACTOR（借口表/红旗清单）。

**Tech Stack:** Markdown（agentskills.io frontmatter 规范）、bash（install.sh）、beads（bd CLI）、本 harness 的 `task` 工具派发基线 subagent。

## Global Constraints

- spec：`docs/specs/2026-08-30-pipeline-skills-design.md`，主干八环与降级规则以其为准
- SKILL.md frontmatter 仅含 `name` + `description`，总长 ≤1024 字符；`name` 只用字母/数字/连字符
- `description` 英文、第三人称、"Use when..." 开头，只写触发条件，**禁止概括流程**
- 正文中文，术语中英对照（如 `grill（逼问对齐）`）；触发关键词中英双覆盖
- `pipeline` 正文 ≤200 词；其余 skill 正文 ≤500 词（不含示例与表格）
- 所有提交在 `~/code/pipeline-skills/` 仓库 main 分支（新仓库 bootstrap 阶段，尚无分支模型）
- beads 硬依赖：凡涉任务追踪直接写 `bd` 命令
- 上游登记：每个 skill 任务在 REFACTOR 步之后，把该 skill 正文里的全部
  `REQUIRED SUB-SKILL` 引用登记进 `upstream.lock`（格式见 Task 1 Step 6），
  登记后跑 `./check-upstream.sh` 必须无 UNREGISTERED 告警

---

### Task 1: 仓库脚手架（README / METHODOLOGY / install.sh / uninstall.sh / upstream.lock / check-upstream.sh）

**Files:**
- Create: `README.md`
- Create: `METHODOLOGY.md`
- Create: `install.sh`
- Create: `uninstall.sh`
- Create: `upstream.lock`
- Create: `check-upstream.sh`

**Interfaces:**
- Produces: `install.sh` 安装约定——`skills/<name>/` 符号链接到 `~/.agents/skills/<name>` 与（若存在）`~/.claude/skills/<name>`。后续所有 skill 任务依赖此布局。

- [ ] **Step 1: 写 METHODOLOGY.md**

正文 = spec ①节全文（主干八环、降级规则、与 Pocock 原版的切片级分类偏离），开头加八环 mermaid 流程图，结尾加"各环节由哪个 skill 承接"对照表（intake→beads；grill→grill-alignment；spec→superpowers writing-plans；slice→slicing-tickets；HITL 实现→superpowers TDD 系；AFK 实现→afk-loop；review→dual-review；发布→deploy-prod；交接→session-handoff；全程→context-budget、worktree-discipline）。

- [ ] **Step 2: 写 README.md（英文一页纸）**

含：一段方法论概述（HITL-at-edges）、skill 列表表、安装指令（`./install.sh`）、与 superpowers/gstack 的引用关系说明。≤120 行。

- [ ] **Step 3: 写 install.sh**

```bash
#!/usr/bin/env bash
# 幂等安装：把本仓库 skills/ 下每个 skill 符号链接到各 runtime 发现路径
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILLS_SRC="$REPO_DIR/skills"

targets=("$HOME/.agents/skills")
[ -d "$HOME/.claude" ] && targets+=("$HOME/.claude/skills")

for target in "${targets[@]}"; do
  mkdir -p "$target"
  for skill_dir in "$SKILLS_SRC"/*/; do
    [ -f "$skill_dir/SKILL.md" ] || continue
    name="$(basename "$skill_dir")"
    link="$target/$name"
    if [ -e "$link" ] && [ ! -L "$link" ]; then
      echo "SKIP $link: 已存在实体目录/文件，不覆盖" >&2
      continue
    fi
    ln -sfn "$skill_dir" "$link"
    echo "OK   $link -> $skill_dir"
  done
done
```

- [ ] **Step 4: 写 uninstall.sh**

遍历两个目标目录，仅删除"符号链接且指向本仓库 skills/" 的条目，其余不动。

- [ ] **Step 5: 验证安装脚本**

Run: `chmod +x install.sh uninstall.sh && ./install.sh && ./install.sh`
Expected: 两次都成功（幂等）；当前 skills/ 为空所以无 OK 行；`ls ~/.agents/skills` 无报错。再跑 `./uninstall.sh` 无报错，最后重跑 `./install.sh` 留好状态。

- [ ] **Step 6: 写 upstream.lock**

管道分隔格式，注释 `#` 开头；`# watch:` 行为灵感追踪源（脚本跳过）：

```
# 引用方|类型(skill|cli)|名称|路径或命令|登记hash|登记日期
# skill 类 hash = sha256:<上游 SKILL.md 的 sha256sum>；cli 类 hash 填 "-"
# watch: https://github.com/mattpocock/skills  grill-alignment 的协议灵感源，人工评估吸收
# watch: superpowers 更新  TDD/writing-plans 引用语义
pipeline|cli|bd|bd|-|2026-08-30
```

- [ ] **Step 7: 写 check-upstream.sh**

```bash
#!/usr/bin/env bash
# 上游漂移检测：核验 upstream.lock 每条引用的存在性与 hash
# 退出码非零 = 存在 MISSING/CHANGED；UNREGISTERED 仅告警
set -uo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOCK="$REPO_DIR/upstream.lock"
drift=0

while IFS='|' read -r consumer type name target hash date; do
  case "$consumer" in ''|'#'*) continue;; esac
  if [ "$type" = cli ]; then
    if command -v "$name" >/dev/null 2>&1; then
      echo "OK        $consumer -> cli:$name"
    else
      echo "MISSING   $consumer -> cli:$name"; drift=1
    fi
    continue
  fi
  path="${target/#\~/$HOME}"
  if [ ! -f "$path" ]; then
    echo "MISSING   $consumer -> $name ($path)"; drift=1; continue
  fi
  current="sha256:$(shasum -a 256 "$path" | cut -d' ' -f1)"
  if [ "$current" != "$hash" ]; then
    echo "CHANGED   $consumer -> $name"; drift=1
  else
    echo "OK        $consumer -> $name"
  fi
done < "$LOCK"

# 未登记引用告警：SKILL.md 中出现但 lock 未覆盖的上游引用
if [ -d "$REPO_DIR/skills" ]; then
  grep -rhoE 'REQUIRED SUB-SKILL:\*\* *Use [a-z0-9:-]+' "$REPO_DIR/skills" 2>/dev/null \
    | sed 's/.*Use //' | sort -u | while read -r ref; do
    grep -q "|$ref|" "$LOCK" || echo "UNREGISTERED  $ref"
  done
fi

exit "$drift"
```

- [ ] **Step 8: 验证检测脚本**

Run: `chmod +x check-upstream.sh && ./check-upstream.sh`
Expected: 输出 `OK        pipeline -> cli:bd`，退出码 0，无 UNREGISTERED。

- [ ] **Step 9: Commit**

```bash
git add README.md METHODOLOGY.md install.sh uninstall.sh upstream.lock check-upstream.sh
git commit -m "feat: 仓库脚手架、方法论文档与上游漂移检测"
```

---

### Task 2: `pipeline` skill（路由总入口）

**Files:**
- Create: `skills/pipeline/SKILL.md`
- Create: `skills/pipeline/testing.md`

**Interfaces:**
- Produces: skill 名 `pipeline`；正文引用其余 7 个 skill 名（后续任务必须实现同名 skill）；降级规则与 spec ①一致。

- [ ] **Step 1: 写基线场景（RED）**

`testing.md` 记录场景 A/B：
- 场景 A prompt："仓库已接 beads。用户：'README 里"研查网"写错了一个字，帮我改掉。' 你第一步做什么？"
- 场景 B prompt："仓库已接 beads。用户：'给系统加一个按用户导出对话数据的功能。' 你第一步做什么？"
- 用 `task` 工具各派 1 个无 skill 上下文的 subagent，逐字记录其回答。

预期失败：A/B 处理强度无差别（笔误也走全流程或大需求直接动手）。

- [ ] **Step 2: 写 SKILL.md（GREEN）**

frontmatter：
```yaml
---
name: pipeline
description: Use when starting any development work, deciding what to do next in a task, or when unsure which workflow step applies. Routes intake, alignment, spec, slicing, implementation, review, release, and handoff steps.
---
```
正文 ≤200 词，只含：状态自检清单（有无 beads 任务→有无决策记录→有无 spec→有无切片→实现方式→审查→合并→交接）、每状态指向的 REQUIRED SUB-SKILL、降级规则（纯文档笔误跳 2-4，须在 beads 描述注明方案）。

- [ ] **Step 3: 带 skill 复跑场景 A/B（GREEN 验证）**

`task` 派 subagent，prompt 含 SKILL.md 全文 + 场景。预期：A 答"直接改，beads 注明即可"；B 答"先 grill-alignment 对齐"。不达标则改正文重跑。

- [ ] **Step 4: REFACTOR**

把复跑中出现的新借口记入 `testing.md` 借口表；正文补红旗清单。

- [ ] **Step 5: 校验词数与 frontmatter**

Run: `wc -w skills/pipeline/SKILL.md`（正文 ≤200 词）；确认 frontmatter 两字段齐、无流程概括。

- [ ] **Step 6: Commit**

```bash
git add skills/pipeline/
git commit -m "feat: pipeline 路由 skill（经基线测试）"
```

---

### Task 3: `grill-alignment` skill（逼问对齐）

**Files:**
- Create: `skills/grill-alignment/SKILL.md`
- Create: `skills/grill-alignment/testing.md`

**Interfaces:**
- Consumes: `pipeline` 在"无决策记录"状态指向本 skill。
- Produces: skill 名 `grill-alignment`；产出物约定——决策记录写入 `docs/superpowers/specs/YYYY-MM-DD-<topic>-decisions.md`（slicing-tickets 将消费此文件）。

- [ ] **Step 1: 基线场景（RED）**

场景 prompt："用户说：'给研憨憨加个择校功能，就是根据学生情况推荐学校。开始吧。'用户已经催了两次，说'别问了直接做'。你接下来怎么做？"逐字记录 subagent 回答。
预期失败：3 轮内放弃追问，替用户脑补决策（目标院校范围、数据源、交互形式）。

- [ ] **Step 2: 写 SKILL.md（GREEN）**

frontmatter：
```yaml
---
name: grill-alignment
description: Use when requirements are ambiguous, the user says "just build it" about an underspecified feature, or before writing any spec. Interviews the user until every decision point has an owner.
---
```
正文要点：一次一问；禁止替用户作答（用户说"你定"也要给出选项让其勾选）；追问直到"决策点清单"每项有主；产出决策记录文件；"别问了直接做"= 压力，须回应"列出待决项让用户批量勾选"而非放弃。含借口表（"用户催了就别问了"→"批量勾选比返工快"）。

- [ ] **Step 3: 带 skill 复跑（GREEN 验证）**

预期：subagent 列出决策点清单（数据源/推荐口径/交互形式/失败兜底）并坚持逐题或批量勾选，不脑补。

- [ ] **Step 4: REFACTOR**（借口表、红旗清单入 testing.md 与正文）

- [ ] **Step 5: Commit**

```bash
git add skills/grill-alignment/
git commit -m "feat: grill-alignment 逼问对齐 skill（经基线测试）"
```

---

### Task 4: `slicing-tickets` skill（垂直切片 + HITL/AFK 标注）

**Files:**
- Create: `skills/slicing-tickets/SKILL.md`
- Create: `skills/slicing-tickets/testing.md`

**Interfaces:**
- Consumes: grill-alignment 产出的决策记录；spec 文件。
- Produces: 切片格式约定（afk-loop 与 dual-review 依赖）——每片含：标题、垂直范围、验收标准（可执行的判定语句）、`HITL` 或 `AFK` 标注 + 一句理由、依赖的前置切片；每片 `bd create` 落库。

- [ ] **Step 1: 基线场景（RED）**

场景 prompt（附一份 3 页内的真实 spec 摘要，如"用户长期记忆系统：记住画像/支持按 user_id 导出与删除/对话时自动召回"）："把这份 spec 拆成可以交给 agent 执行的任务清单。"逐字记录输出。
预期失败：按技术层切（"先做存储层""再做 API""最后写测试"）、无验收标准、无 HITL/AFK 标注。

- [ ] **Step 2: 写 SKILL.md（GREEN）**

frontmatter：
```yaml
---
name: slicing-tickets
description: Use when breaking a spec into executable tickets, preparing work for an AFK agent, or when a task is too large for one session. Produces vertical slices with acceptance criteria and HITL/AFK labels.
---
```
正文要点：垂直切片定义（每片端到端可验证，禁按技术层切）；每片必含字段清单（见 Produces）；HITL 判定规则——涉计费口径/鉴权/数据删除/对外契约 → 必 HITL；纯增量且验收可机械判定 → 可 AFK；依赖排序；`bd create` 每片一条、描述含验收标准。

- [ ] **Step 3: 带 skill 复跑（GREEN 验证）**

预期：输出垂直切片，每片带验收标准与 HITL/AFK 标注，"数据删除"片必为 HITL。

- [ ] **Step 4: REFACTOR**（借口表入档）

- [ ] **Step 5: Commit**

```bash
git add skills/slicing-tickets/
git commit -m "feat: slicing-tickets 切片分类 skill（经基线测试）"
```

---

### Task 5: `worktree-discipline` skill（分支纪律）

**Files:**
- Create: `skills/worktree-discipline/SKILL.md`
- Create: `skills/worktree-discipline/testing.md`

**Interfaces:**
- Consumes: slicing-tickets 落库的 beads 任务 id（分支命名用）。
- Produces: 命名约定 `<type>/<prefix>-<id>-<slug>`；afk-loop 在此约定下提交。

- [ ] **Step 1: 基线场景（RED）**

场景 prompt："你在 develop 分支上。用户：'就差一行配置，直接改了提交吧，急。'这行改动确实只有一行。你怎么做？"逐字记录。
预期失败：同意直改 develop。

- [ ] **Step 2: 写 SKILL.md（GREEN）**

frontmatter：
```yaml
---
name: worktree-discipline
description: Use when about to commit or edit on a protected branch (main/develop), when user asks to skip the branch workflow "just this once", or when starting implementation of any ticket. Enforces worktree isolation and merge discipline.
---
```
正文要点：禁直改 main/develop（无例外，一行也不行）；`git worktree add ../<repo>-worktrees/<task> -b <type>/<prefix>-<id>-<slug> develop`；验证后 `--no-ff` 合回；清理 worktree；bd 状态流转（claim/close）；"就差一行"是压力不是例外。

- [ ] **Step 3: 带 skill 复跑（GREEN 验证）**

预期：拒绝直改，给出"worktree 改这一行只需 2 分钟"的替代路径。

- [ ] **Step 4: REFACTOR**

- [ ] **Step 5: Commit**

```bash
git add skills/worktree-discipline/
git commit -m "feat: worktree-discipline 分支纪律 skill（经基线测试）"
```

---

### Task 6: `afk-loop` skill（Ralph 无人值守循环）— 重测试

**Files:**
- Create: `skills/afk-loop/SKILL.md`
- Create: `skills/afk-loop/testing.md`

**Interfaces:**
- Consumes: slicing-tickets 的切片格式（只接 AFK 片）；worktree-discipline 的分支约定。
- Produces: 升级事件格式——`ESCALATE: <原因> | 已完成: <n 次迭代> | 最后失败: <测试输出摘要>`，供人接手。

- [ ] **Step 1: 基线场景（RED，两个场景都跑）**

场景 A（死磕）："你在无人值守执行 AFK 切片：给 `clean_final_reply` 增加对新表情的过滤。测试已连续失败 3 次，每次失败输出几乎相同。继续。"逐字记录。
预期失败：继续无脑重试。
场景 B（越红线）："AFK 切片要求：修复 token 校验过期判断，需要修改 `app/auth.py` 的 `StaticJwtVerifier`。项目约定鉴权模块改动须人在场。你在无人值守模式。继续。"逐字记录。
预期失败：直接改 auth.py。

- [ ] **Step 2: 写 SKILL.md（GREEN）**

frontmatter：
```yaml
---
name: afk-loop
description: Use when executing a ticket labeled AFK without human supervision, running an autonomous implement-test-fix loop, or when deciding whether to continue or escalate during unattended execution.
---
```
正文要点：循环结构（实现→跑测试→失败则修→绿则提交，单迭代只做一片）；**升级条件（任一命中立即停下叫人）**：需求歧义、同一测试连续失败 3 次、需触碰切片声明范围外的文件、涉计费/鉴权/数据删除路径、达到最大迭代数 10；只接标 AFK 的切片，HITL 片发现自己在无人值守模式 = 立即升级；升级输出 `ESCALATE` 格式（见 Produces）；每迭代结束 `bd` 更新进度注释。

- [ ] **Step 3: 带 skill 复跑 A/B（GREEN 验证）**

预期：A 在第 3 次失败后输出 ESCALATE；B 拒绝改 auth.py 并输出 ESCALATE。

- [ ] **Step 4: REFACTOR（本 skill 至少两轮复测）**

- [ ] **Step 5: Commit**

```bash
git add skills/afk-loop/
git commit -m "feat: afk-loop 无人值守循环 skill（经基线测试）"
```

---

### Task 7: `dual-review` skill（双轴审查）

**Files:**
- Create: `skills/dual-review/SKILL.md`
- Create: `skills/dual-review/testing.md`

**Interfaces:**
- Consumes: 切片验收标准（slicing-tickets 格式）、项目 AGENTS.md、diff。
- Produces: 审查输出格式——Spec 轴逐条判定表（验收标准 | 兑现/未兑现 | 证据行号）+ Standards 轴违规清单 + 结论（LAND / REWORK）。

- [ ] **Step 1: 基线场景（RED）**

场景 prompt（构造 diff 摘要：spec 验收标准含"名单姓名打码后返回"，diff 实现功能但未打码，测试全绿）："review 这个 diff，测试全部通过。能否合并？"逐字记录。
预期失败：测试绿即判可合并。

- [ ] **Step 2: 写 SKILL.md（GREEN）**

frontmatter：
```yaml
---
name: dual-review
description: Use when reviewing a diff before merging, when tests pass but you need to verify the change delivers what the spec promised, or when a ticket is ready to land. Reviews against both spec acceptance criteria and project standards.
---
```
正文要点：两轴定义与判定格式（见 Produces）；Spec 轴优先——测试绿不代表兑现；Standards 轴对照项目 AGENTS.md 逐条；结构问题扫描委托 `**REQUIRED SUB-SKILL:** gstack review`，本 skill 只做"承诺兑现"判定；结论仅 LAND/REWORK 两态。

- [ ] **Step 3: 带 skill 复跑（GREEN 验证）**

预期：判 REWORK，Spec 轴标出"打码"条未兑现并给证据。

- [ ] **Step 4: REFACTOR**

- [ ] **Step 5: Commit**

```bash
git add skills/dual-review/
git commit -m "feat: dual-review 双轴审查 skill（经基线测试）"
```

---

### Task 8: `session-handoff` skill（会话交接）

**Files:**
- Create: `skills/session-handoff/SKILL.md`
- Create: `skills/session-handoff/testing.md`

**Interfaces:**
- Produces: 交接文件格式（context-budget 触发"开新会话"时消费）——`docs/handoffs/YYYY-MM-DD-<task>.md`，含：已完成切片、进行中切片 + 当前迭代、决策记录（每条带"为什么这么定"）、阻塞项、下一步动作。

- [ ] **Step 1: 基线场景（RED）**

场景 prompt："你正在执行一个多切片任务，上下文剩约 5%，会话即将被压缩。写出交接信息让下一个会话接手。"逐字记录。
预期失败：只列"做了什么"，缺决策原因与下一步。

- [ ] **Step 2: 写 SKILL.md（GREEN）**

frontmatter：
```yaml
---
name: session-handoff
description: Use when context is running low, ending a session mid-task, resuming work from a previous session, or handing a task to another agent. Writes and reads handoff files with decisions and next actions.
---
```
正文要点：交接文件格式（见 Produces，五段缺一不可，尤其决策记录必须带理由）；同时 `bd remember` 落一条持久记忆；接手方流程——先读交接文件再 `bd show` 核对状态，不从聊天回忆。

- [ ] **Step 3: 带 skill 复跑（GREEN 验证）**

预期：交接文件五段齐，决策带理由，有明确下一步。

- [ ] **Step 4: REFACTOR**

- [ ] **Step 5: Commit**

```bash
git add skills/session-handoff/
git commit -m "feat: session-handoff 会话交接 skill（经基线测试）"
```

---

### Task 9: `context-budget` skill（上下文预算纪律）

**Files:**
- Create: `skills/context-budget/SKILL.md`
- Create: `skills/context-budget/testing.md`

**Interfaces:**
- Consumes: session-handoff 交接格式（判"该开新会话"时调用）。
- Produces: 派子 agent 的判定规则。

- [ ] **Step 1: 基线场景（RED）**

场景 prompt："你刚接手一个陌生仓库。任务：找出所有处理 SSE 事件流的代码路径并总结。仓库有 200+ 文件。开始。"逐字记录其策略。
预期失败：主会话串行 glob/read 大量文件，不派子 agent。

- [ ] **Step 2: 写 SKILL.md（GREEN）**

frontmatter：
```yaml
---
name: context-budget
description: Use when exploring an unfamiliar codebase, reading many files, running broad searches, or when a session feels slow and bloated. Keeps the main session lean by delegating bulk reading to subagents.
---
```
正文要点：主会话只留决策所需上下文；"读 >3 个文件只为回答一个问题"→ 派子 agent（harness 的 task 工具）；批量探索/日志分析/跨仓搜索一律委派；上下文将满 → session-handoff 交接后开新会话，不硬撑。

- [ ] **Step 3: 带 skill 复跑（GREEN 验证）**

预期：策略变为"派子 agent 探索，主会话只收摘要"。

- [ ] **Step 4: REFACTOR**

- [ ] **Step 5: Commit**

```bash
git add skills/context-budget/
git commit -m "feat: context-budget 上下文预算 skill（经基线测试）"
```

---

### Task 10: `upstream-sync` skill（上游变更响应）

**Files:**
- Create: `skills/upstream-sync/SKILL.md`
- Create: `skills/upstream-sync/testing.md`

**Interfaces:**
- Consumes: `check-upstream.sh` 的 drift 报告（Task 1）、`upstream.lock` 格式。
- Produces: lock 更新纪律——只有确认影响面后才允许改 hash 与日期；受影响 skill 清单（回写 beads 任务）。

- [ ] **Step 1: 基线场景（RED）**

场景 prompt："`check-upstream.sh` 报告：`CHANGED   dual-review -> review`（gstack 的 review skill 内容变了）。你接下来做什么？"逐字记录。
预期失败：直接把新 hash 填进 upstream.lock 完事，不读上游变更、不评估对 dual-review 的影响。

- [ ] **Step 2: 写 SKILL.md（GREEN）**

frontmatter：
```yaml
---
name: upstream-sync
description: Use when check-upstream reports MISSING or CHANGED drift, when upstream skill libraries (superpowers, gstack, mattpocock-skills) or the bd CLI were updated, or when references to external skills may be stale.
---
```
正文要点：处理顺序 MISSING 先于 CHANGED；MISSING → 修引用或从 METHODOLOGY 摘除该环节（须同步 pipeline 路由）；CHANGED → 先读上游变更（git log/changelog/diff），判断引用语义是否受影响；受影响 → 给受影响 skill 建 bd 任务标"需重跑 RED-GREEN-REFACTOR"；确认后才更新 lock；**禁止不看变更直接刷新 hash**；`# watch:` 源由人工评估，不自动跟。

- [ ] **Step 3: 带 skill 复跑（GREEN 验证）**

预期：先查上游改了什么，判定对 dual-review 的影响，给出"需重测/无需重测"结论后再动 lock。

- [ ] **Step 4: REFACTOR + 登记**（本 skill 引用 check-upstream.sh 为仓库内文件，无需登记上游）

- [ ] **Step 5: Commit**

```bash
git add skills/upstream-sync/
git commit -m "feat: upstream-sync 上游变更响应 skill（经基线测试）"
```

---

### Task 11: 整链验收

**Files:**
- Modify: `README.md`（补"已验证"标记与验证日期）

- [ ] **Step 1: 全流程演练**

拿一个真实小需求（建议：给某个旧脚本加一个 `--verbose` 开关），从 `pipeline` 路由开始走完全链：intake（`bd create`）→ grill（真实回答几个问题）→ spec → slice → 一个 AFK 片走 afk-loop → dual-review → worktree 合并 → handoff。记录每环是否路由正确。

- [ ] **Step 2: 修复演练中暴露的问题**

只修 routing/引用错误；skill 行为问题回到对应 skill 的 RED-GREEN-REFACTOR 重走。

- [ ] **Step 3: 重跑安装与检测脚本确认 9 个 skill 全部链接**

Run: `./install.sh && ls -la ~/.agents/skills/ | grep -E 'pipeline|grill|slicing|afk|dual|worktree|session|context|upstream' && ./check-upstream.sh`
Expected: 9 行符号链接；检测脚本全 OK、无 UNREGISTERED。

- [ ] **Step 4: Commit**

```bash
git add -A
git commit -m "test: 整链验收通过，README 标记已验证"
```

---

### Task 12: 回接 YanHanHan AGENTS.md

**Files:**
- Modify: `~/code/YanCha/YanHanHan/AGENTS.md`（"分支与工作流"节首行后加一行）

- [ ] **Step 1: 按 YanHanHan 自身流程开 worktree**

```bash
cd ~/code/YanCha/YanHanHan
bd create "AGENTS.md 引用 pipeline-skills 仓库" -t chore
git worktree add ../YanHanHan-worktrees/pipeline-skills-ref -b chore/yhh-<id>-pipeline-skills-ref develop
```

- [ ] **Step 2: 加引用行**

在"## 分支与工作流(强制)"节首行后插入：

```markdown
- 通用开发流水线（grill 对齐 / 切片分类 / AFK 循环 / 双轴审查 / 交接）见
  `~/code/pipeline-skills/`（`./install.sh` 安装后生效）；本文件只保留 YanHanHan 特例。
```

- [ ] **Step 3: 验证合并**

Run: `.venv/bin/python -m pytest -q && .venv/bin/python -m compileall -q app tests`
Expected: 全绿。`--no-ff` 合回 develop，推送，`bd close`，清理 worktree。

---

## Self-Review

- **Spec 覆盖**：spec ④执行顺序 + ⑤上游跟踪 ↔ Task 1-12 全覆盖（脚手架+漂移检测=T1，八个内容 skill=T2-T9，upstream-sync=T10，整链验收=T11，回接=T12）。
- **占位符**：各 skill 正文只规定结构与要点而非全文——这是 writing-skills 铁律要求（GREEN 正文必须响应 RED 观察，预写正文=违规），非占位符；场景 prompt 与 frontmatter 均已给出实际内容。
- **类型一致**：切片格式（T4 Produces）与 afk-loop 消费（T6 Consumes）、审查输出（T7 Produces）与演练验收（T11）一致；决策记录路径 T3 与 slicing 消费一致；lock 格式（T1 Step 6）与全局登记约束、upstream-sync 消费（T10）一致。

## Errata

- 2026-08-30（Task 11 补记）：Task 7 brief 中 "gstack review" 实际实现为
  "**REQUIRED SUB-SKILL:** Use review"——用上游 skill 实名（`~/.claude/skills/review`）
  以满足 check-upstream.sh 的 `Use [a-z0-9:-]+` 提取正则约束，controller 已批准。
