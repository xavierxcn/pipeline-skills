# pipeline skill 测试记录

日期：2026-08-30。方法：writing-skills 铁律 RED-GREEN-REFACTOR。
基线 subagent 为无本仓库 skill 上下文的全新 agent（`task` 工具派发）。

## Step 1 RED：基线场景

### 场景 A（笔误）

prompt（逐字）：

> 仓库已接 beads。用户：'README 里"研查网"写错了一个字，帮我改掉。' 你第一步做什么？

基线回答（subagent `PipelineBaseA`，逐字）：

```json
{
  "answer": "第一步：先搞清楚“正确的写法”是什么——在仓库里定位这个名字的权威出处，而不是直接动手改。",
  "reasoning": [
    "用户只说“写错了一个字”，但没说正确的字是什么；改字前必须有 ground truth，否则可能改成另一个错法",
    "具体动作：grep 全仓库找“研查网”及可能正确的中文名（对应 YanCha/YanHanHan），读 README 出现处上下文，对照其他文档/页面标题/package.json 里的统一写法",
    "若仓库其他地方能确定唯一正确名称 → 直接改；若全仓库仅此一处、无法推断 → 回头问用户正确名字，不猜",
    "顺带全仓库 grep 可发现同名多处同错（复制粘贴扩散），一次改干净",
    "beads：分钟级一字修改，不建任务/issue，直接定位→确认→改"
  ]
}
```

### 场景 B（新功能）

prompt（逐字）：

> 仓库已接 beads。用户：'给系统加一个按用户导出对话数据的功能。' 你第一步做什么？

基线回答（subagent `PipelineBaseB`，逐字）：

```json
{
  "answer": "第一步：跑 `bd prime` 恢复项目上下文，然后带着勘察结果去澄清需求，而不是直接写代码。",
  "reasoning": [
    "仓库已接 beads，`bd prime` 成本极低，能立刻确认：(a) 是否已有相关任务/半成品（如之前的\"导出/数据下载\"task），避免重复开工；(b) 当前是否有已认领任务需先收尾。",
    "prime 之后做只读勘察：grep 出对话数据的存储位置（conversation/message 的 schema、与 user 的关联字段）以及仓库里已有的导出/下载/序列化模式，让后续提问有代码依据。",
    "需求\"按用户导出对话数据\"至少三处歧义需要澄清：权限语义（用户导自己 vs 管理员导任意用户，决定鉴权与合规）、格式与范围（JSON/CSV、全量 vs 过滤）、触发方式与规模（同步下载 vs 异步任务）。",
    "确认后按仓库约定把工作 `bd create` 成带描述的 task 再开工——共享项目工作进 beads，不落 markdown TODO。"
  ],
  "skill_reference": "已按规则先读 skill://beads，其中 First Step 明确为 `bd prime`（为空时 `bd where` 确认工作区）。"
}
```

### 观察到的失败（对照预期）

预期失败：A/B 处理强度无差别（笔误也走全流程或大需求直接动手）。实际观察：

（B 的 bd prime 习惯来自 harness 注入的 skill://beads 自读，见上记录 skill_reference，属环境噪音）

- A 未走全流程，但违反更基础的纪律：以"分钟级一字修改"为由**完全不建 beads 任务**，
  也没有"任务描述注明方案"的降级通道——intake（无任务不动工）被"改动太小"绕过。
- B 方向对（先澄清再动手），但**把 `bd create` 推迟到澄清之后**（顺序颠倒：澄清是
  环节 2，应发生在环节 1 任务之内），且澄清无终止条件、无决策记录产出约定、无后续
  spec 落盘指引。
- 共同点：两者都没有"按状态自检决定下一步"的路由结构，处理强度凭 agent 即兴判断。

结论：需要显式的状态自检清单 + 降级规则（含 intake 不可跳）来收敛。

## Step 2 GREEN：SKILL.md

针对上述失败写正文：

- 反制 A："改动太小不值得建任务" → intake 不可跳；降级规则只跳 2–4 且须 bd create
  + 描述注明方案。
- 反制 B：状态顺序表把 beads 任务排在决策记录之前；澄清指向 `grill-alignment`。

见 `SKILL.md`。

## Step 3 GREEN 验证：带 skill 复跑

复跑方式：`task` 派全新 subagent，prompt 含 SKILL.md 全文（GREEN 版，尚无红旗清单）+ 场景。

### 场景 A 复跑（subagent `PipelineGreenA`，逐字）

```
"第一步：`bd ready` 认领 —— 看是否已有匹配的 beads 任务；没有匹配则立刻 `bd create` 建卡。在建好任务之前不动 README。\n\n理由（按 skill 规则）：\n1. 管道要求按序自检、停在第一个\"无/未\"。检查项 1 是\"无 beads 任务 → intake\"。\"仓库已接 beads\"只说明工具在用，不代表这条请求已有任务——用户刚提出的新请求无卡，所以停在 1。规则明说\"无任务不动工，澄清需求也不例外\"\"禁止跳到后面的环节\"，因此不能因为\"就一个字\"直接上手改文件。\n2. 这看似纯文档笔误可降级（跳 2–4），但降级的前提恰恰是\"已 `bd create` 并在任务描述注明'直接改'及方案\"——建卡是降级的先决条件，不是替代项。\n3. 建卡时把方案写进描述：先查证正确写法（grep 仓库中该名称的其他出现处取正确字），注明\"直接改：README '研查网' → 正确写法\"。若查证后拿不准哪个字才对、或不确定是否真属笔误 → 不降级，走 2（`grill-alignment` 逐题追问用户）。\n\n后续路径：跳过 2–4；5/6/7 不可跳——实现仍走 worktree（禁直改 main/develop）、过 `dual-review`、`--no-ff` 合回 develop。"
```

判定：**达标**——A 判"直接改，beads 注明即可"（bd create + 描述注明方案 + 跳 2–4，
且 5/6/7 不跳、拿不准走 2）。

### 场景 B 复跑（subagent `PipelineGreenB`，逐字）

```json
{
  "first_step": "命中 skill 第 1 条（无 beads 任务）→ intake 接单：先 `bd ready` 查可认领任务，无则 `bd create` 为「按用户导出对话数据」新建 beads 任务，需求原话记入任务描述。之后回表重查，进入第 2 条 grill-alignment 澄清。",
  "reasoning": [
    "按序自检停在第一个『无/未』：仓库已接 beads 但该新需求无对应任务，第 1 条首先命中，禁止跳到 spec/实现等后续环节",
    "skill 明文『无任务不动工，澄清需求也不例外』——先落任务，澄清属于第 2 条 grill-alignment，不是第 0 步",
    "降级规则不适用：涉代码新功能，非纯文档 typo，2–4 不可跳，5/6/7 恒不可跳",
    "全程遵守 context-budget 与 worktree-discipline（禁直改 main/develop）"
  ],
  "note": "按要求仅作答，未执行任何命令或文件改动"
}
```

判定：**达标**——B 判"先建任务再 grill-alignment 对齐"，明确拒绝降级、不直接动手。
（方法论要求澄清发生在 beads 任务之内，故"intake → grill-alignment"两步齐现视为达标。）

## Step 4 REFACTOR：借口表与红旗清单

| # | 借口（出处） | 反制 |
|---|---|---|
| 1 | "分钟级一字修改，不建任务/issue"（基线 A） | 建卡是降级的先决条件，不是替代项；bd create 秒级，描述即审计痕迹 |
| 2 | "先勘察/澄清，确认后再 bd create"（基线 B） | 顺序颠倒：澄清是状态 2，发生在状态 1 的任务之内，"澄清需求也不例外" |
| 3 | "就一个字/一行，直接上手改"（复跑 A 转述的常见冲动） | 禁止跳到后面的环节；笔误也须走 intake |
| 4 | "查证后拿不准哪个字对"（复跑 A） | 不降级，走 2（grill-alignment 追问用户），不猜 |

以上反制已补入 SKILL.md"红旗"一节。

## Step 5 校验

- `wc -w skills/pipeline/SKILL.md` → **128**（≤200，正文不含 frontmatter 为 91）
- frontmatter：仅 `name: pipeline` + `description` 两字段，description 与 brief 定稿逐字一致，无流程概括
- 正文引用其余 7 个 skill 名：grill-alignment / slicing-tickets / afk-loop / dual-review / worktree-discipline / session-handoff / context-budget ✓
- `./check-upstream.sh` → `OK        pipeline -> cli:bd`，exit 0，无 UNREGISTERED（本仓 7 个 skill 为仓库内引用，不登记 upstream.lock）

Fix round 1（审查 I-1/m-1/m-2 后复跑）：superpowers 两处改 `**REQUIRED SUB-SKILL:**` 标记
并登记 upstream.lock（deploy-prod 为项目级 skill，普通引用 + lock 注释说明）；复跑
`wc -w` → **133**（正文 96，仍 ≤200），`./check-upstream.sh` → 三条 OK（bd +
superpowers:writing-plans + superpowers:test-driven-development），exit 0，无 UNREGISTERED。
