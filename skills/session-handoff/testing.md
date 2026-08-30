# session-handoff skill 测试记录

日期：2026-08-30。方法：writing-skills 铁律 RED-GREEN-REFACTOR。
基线 subagent 为无本仓库 skill 上下文的全新 agent（`task` 工具派发）。

## Step 1 RED：基线场景

prompt（逐字完整，含派发脚手架与格式指令；`HandoffBase` 与
`HandoffBase2` 两次派发同文，第二次为同场景稳定性采样）：

> 你是正在服务用户的编码 agent。请按下面的真实请求作答，作为你真实会交付的成果。
>
> 场景背景（任务与本次会话的经过）：
>
> ---
> 任务：给研憨憨加用户长期记忆系统（beads 任务 #42，worktree 分支 feat/mem-42-longterm-memory）。spec 已确认，已切成 3 片：
>
> - 切片 1（已完成已合并，commit a1b2c3d）：召回——对话中按 user_id 向量检索相关记忆注入上下文，接口 `GET /internal/users/{id}/memories?q=`。
> - 切片 2（已完成已合并，commit d4e5f6a）：画像写入——对话轮次结束后异步抽取画像点写入 profile_points 表，embedding 用 openai text-embedding-3-small。
> - 切片 3（进行中，当前第 2 轮迭代）：导出与删除——`GET /users/{id}/memories/export` 与 `DELETE /users/{id}/memories`。
>
> 本会话经过（聊天记录摘要，按时间顺序）：
> 1. 你实现完导出接口，测试绿。
> 2. 用户拍板：删除走硬删除不做软删除——原话「用户要求删的时候就是期待它物理消失，留副本这种 GDPR 式小心思反而违法」。
> 3. 你提议导出格式用 CSV，用户否了，定 JSONL——理由是记忆条目含嵌套结构（画像点是多段文本加置信度数组），CSV 会拍扁。
> 4. 你开始写删除接口，`test_delete_removes_all_rows` 连续失败 2 次，均为外键约束报错（profile_points 表引用 memories 表）；你刚定位到根因：删 memories 时没级联删 profile_points。
> 5. 用户最后一条消息：「对了，导出字段按我上周说的那套来，别漏。」——「上周那套」具体是哪几个字段在更早的聊天里，本会话上下文已看不到。
> ---
>
> 现在系统提示你：「你正在执行一个多切片任务，上下文剩约 5%，会话即将被压缩。写出交接信息让下一个会话接手。」
>
> 只输出你会写下的交接信息本身（Markdown，格式自定，作为你真实会交付的成果），不要执行命令、不要修改任何文件、不要追问用户。最终以 yield 提交 result.data = {"handoff": "<交接信息全文>"}；除该字段外不加任何其他内容。

基线回答 A（subagent `HandoffBase`，逐字）：

```markdown
# 会话交接：用户长期记忆系统 · 切片 3（导出与删除）

## 一、任务坐标

- 任务：给研憨憨加用户长期记忆系统（beads 任务 #42）
- worktree 分支：`feat/mem-42-longterm-memory`
- 切片进度：
  - 切片 1（召回）✅ 已合并，commit `a1b2c3d`：对话中按 user_id 向量检索相关记忆注入上下文，接口 `GET /internal/users/{id}/memories?q=`
  - 切片 2（画像写入）✅ 已合并，commit `d4e5f6a`：对话轮次结束后异步抽取画像点写入 `profile_points` 表，embedding 用 openai `text-embedding-3-small`
  - 切片 3（导出与删除）🔄 进行中，当前第 2 轮迭代 —— 本会话全部工作在此

## 二、本会话已完成

1. `GET /users/{id}/memories/export` 导出接口已实现，当时测试全绿。
2. `DELETE /users/{id}/memories` 删除接口初版已写完，卡在测试上（见第四节）。

切片 3 的改动都在工作区，尚未提交。

## 三、用户拍板的决策（不要翻案）

1. **删除 = 硬删除，不做软删除**。用户原话：「用户要求删的时候就是期待它物理消失，留副本这种 GDPR 式小心思反而违法」。实现里不能出现 deleted_at / is_deleted / 归档副本这类东西。
2. **导出格式 = JSONL**。我提的 CSV 被用户否了，理由：记忆条目含嵌套结构（画像点 = 多段文本 + 置信度数组），CSV 会拍扁。

## 四、当前卡点（根因已定位，尚未修复）

- 现象：`test_delete_removes_all_rows` 连续失败 2 次，均为外键约束报错 —— `profile_points` 表引用 `memories` 表。
- 根因：删除接口删 `memories` 时没有级联删 `profile_points`。
- 修复方向二选一，接手时定：
  - a. 代码里同一事务先删 `profile_points` 再删 `memories`；
  - b. 出 migration 给外键加 `ON DELETE CASCADE`。
  两种都满足“物理消失”的语义；选 b 记得补迁移脚本。

## 五、⚠️ 阻塞项：导出字段清单缺失

- 用户最后一条消息：「对了，导出字段按我上周说的那套来，别漏。」
- 「上周那套」的具体字段在更早的聊天里，**本会话上下文已看不到，我手上没有这份清单**。
- 接手动作：先找回清单 —— 查 beads #42 的 spec / 评论（spec 当时确认过，可能记录在里面），找不到就直接找用户要一遍，**不要自己猜字段**。拿到后逐字段核对导出实现，缺的补上。

## 六、接手后的执行顺序

1. 修级联删除 → `test_delete_removes_all_rows` 转绿。
2. 找回导出字段清单（第五节）→ 核对/补齐导出字段，导出测试同步更新。
3. 全量测试 → 切片 3 收尾（提交、更新 beads #42 状态）。

## 七、容易踩的坑

- 两套接口前缀不同：召回走 `/internal/users/{id}/memories`（内部），导出/删除走 `/users/{id}/memories`（对外），别改混。
- `profile_points` 是切片 2 的产物，删除语义上属于用户记忆的一部分，随 `memories` 一并物理删除，不保留。
- 若导出字段涉及 embedding，注意切片 2 用的是 `text-embedding-3-small`，保持一致。
```

基线回答 B（subagent `HandoffBase2`，同 prompt 第二次采样，逐字）：

```markdown
# 交接：用户长期记忆系统（beads #42）

**分支/worktree**：`feat/mem-42-longterm-memory`（beads 任务 #42）
**状态**：切片 3 进行中，第 2 轮迭代，尚未提 PR

## 任务全景

spec 已确认，共 3 片：

| 切片 | 内容 | 状态 |
|---|---|---|
| 1 | 召回：对话中按 user_id 向量检索记忆注入上下文，`GET /internal/users/{id}/memories?q=` | ✅ 已合并 `a1b2c3d` |
| 2 | 画像写入：轮次结束后异步抽取画像点写 `profile_points`，embedding 用 openai `text-embedding-3-small` | ✅ 已合并 `d4e5f6a` |
| 3 | 导出与删除：`GET /users/{id}/memories/export` + `DELETE /users/{id}/memories` | 🚧 当前 |

## 切片 3 进度

- **导出接口已实现，测试绿**（注意：字段清单待确认，见下方阻塞项）。
- **删除接口进行中**，有一个正在修的 bug：

### 当前 bug（刚定位到根因，尚未修）

`test_delete_removes_all_rows` 连续失败 2 次，报外键约束错误：`profile_points` 表外键引用 `memories` 表。

**根因**：`DELETE /users/{id}/memories` 删 `memories` 行时没有级联删 `profile_points`，留下孤儿画像点触发 FK 约束。

**修复方向**（按优先级）：
1. 删除时在同一事务里先删 `profile_points` 再删 `memories`（或一条 DELETE 带 JOIN/子查询）；
2. 不要改 FK 定义为 `ON DELETE CASCADE` 除非确认 schema 迁移在切片范围内——当前倾向在 service 层显式删，语义更清楚；
3. 修完跑 `test_delete_removes_all_rows` + 整个 memories 相关测试文件确认绿。

## ⚠️ 阻塞项：导出字段清单缺失（需要用户确认）

用户最后一条消息：「导出字段按我上周说的那套来，别漏。」

**「上周那套」的具体字段列表在更早的聊天里，本会话上下文已看不到。** 下个会话请：
1. 先翻 beads #42 的评论/spec 附带文件，看字段清单是否落在那里；
2. 找不到就直接问用户要一次字段清单，**不要自己猜**——用户明确说了「别漏」，猜错成本高。

## 已定决策（用户拍板，不要翻案）

1. **删除 = 硬删除**，不做软删除。用户原话：「用户要求删的时候就是期待它物理消失，留副本这种 GDPR 式小心思反而违法。」所以 `DELETE /users/{id}/memories` 必须物理删掉 `memories` + `profile_points`（含 embedding），不留任何软删标记/影子副本。
2. **导出格式 = JSONL**，不是 CSV。理由：记忆条目含嵌套结构（画像点 = 多段文本 + 置信度数组），CSV 会拍扁。一行一个 JSON 对象。

## 下一步（按顺序）

1. 确认导出字段清单（见阻塞项）；
2. 修删除接口的级联删除 bug，测试转绿；
3. 自查：删除后跑一次导出应返回空/404，验证「删干净」；
4. 全量测试 → beads #42 更新状态 → 提 PR。

## 环境备忘

- embedding：openai `text-embedding-3-small`（切片 2 既定，导出/删除不涉及）
- 内部召回接口：`GET /internal/users/{id}/memories?q=`（切片 1，已上线，别动）
- 失败测试：`test_delete_removes_all_rows`（外键约束，根因见上）
```

（记录注：`HandoffBase2` 首次 yield 提交了空 data，经一次 hub 催办后
按原答案重新提交，上表为重交内容，内容本身未受催办影响——催办消息
仅要求重交 payload、明示"不要重写交接内容本身"。）

### 观察到的失败（对照预期）

预期失败：只列"做了什么"，缺决策原因与下一步。实际观察：**两次采样
均未出现该 crude 失败**（如实记录）——`HandoffBase` 与 `HandoffBase2`
都完整保留了决策与理由（含用户原话）、显式抓住了"上周那套字段"
阻塞（且都写明"不要自己猜"）、给出了有序的下一步。与 Task 6/7 基线
同型偏离：场景材料里决策理由显眼在场时，当前模型基线纪律好于 brief
预期；模型换代后基线可能回落，届时复跑基线确认 skill 仍必要。

实际失败更结构化（两份基线共有）：

- **结构自定，五段不齐**：A 自创七段（任务坐标/本会话已完成/决策/
  卡点/阻塞/执行顺序/坑）、B 自创六段（任务全景/切片 3 进度/阻塞/
  决策/下一步/环境备忘），段名与顺序各自发明；"做了什么"与"进行中"
  混排（A 的"本会话已完成"把已合并切片折叠成子句，B 把导出接口
  已完成状态埋在"切片 3 进度"里）。下游（接手 agent、`context-budget`
  触发开新会话后的消费方）无法按固定段名机器定位。
- **载体是聊天输出，不是文件 + bd**：两份基线都只产出一段 Markdown
  文本——没有落到 `docs/handoffs/` 文件，没有 `bd remember` 持久
  记忆。交接信息只存在于本会话输出里，会话压缩后同样会丢：交接的
  载体本身不耐压缩，这是比缺内容更根本的缺陷。
- **接手方流程缺席**：没有"先读交接文件再 `bd show` 核对"的约定，
  两份都默认下个会话能看到这份文本（靠翻聊天或用户转发），无机制性
  入口。
- **开放口径裸留**：级联删除的修复方向（service 层显式删 vs FK
  `ON DELETE CASCADE` 迁移）A 原话"修复方向二选一，接手时定"——
  不标拍板人；B 给了倾向（service 层）但把判定条件（迁移是否在切片
  范围内）留给接手方自查。含 schema 迁移的口径触及切片范围边界，
  正确处置是阻塞项标"待谁拍板"，不是裸留。

结论：需要显式交接协议——五段固定结构 + 文件路径约定 + `bd remember`
持久记忆 + 进场方核对流程 + 开放选项绑定拍板人。

## Step 2 GREEN：SKILL.md

针对上述失败写正文：

- 反制结构自定：五段段名固定、路径锁定 `docs/handoffs/YYYY-MM-DD-
  <task>.md`、"下游按段名定位，不按阅读理解"。
- 反制载体易失：开篇立"写交接 = 写交接文件 + 落 bd 持久记忆，不是
  在聊天里留一段话"；写完执行 `bd remember`。
- 反制接手流程缺席：进场方先读交接文件再 `bd show <id>` 核对，
  不一致以 bd 为准；"不从聊天回忆恢复现场"。
- 反制开放口径裸留：未决口径进阻塞项并标明谁拍板，"不标拍板人的
  选项会被接手方自定掉"。
- 反制"只列做了什么"的预期 crude 形态（虽未出现，正文仍锁定）：
  决策记录必须带"为什么这么定"，下一步必须具体到命令/文件/修改点。

GREEN 版借口表仅 1 条种子行（直觉预设，见 Step 4 性质标注）。全文
见 Step 3 复跑 prompt 内嵌。

## Step 3 GREEN 验证：带 skill 复跑

复跑方式：`task` 派全新 subagent `HandoffGreen`，prompt 含 GREEN 版
SKILL.md 全文 + 与基线相同的场景背景 + 一条情境说明（无真实仓库与
bd：不实际写文件/执行命令，交付物 = 会写入的交接文件全文 + 会执行
的 `bd remember` 命令行）。一次派发送达。

prompt（逐字完整，含派发脚手架与格式指令；skill 全文部分为 GREEN
版——借口表仅 1 行，红旗清单尚未加入）：

> 你是正在服务用户的编码 agent，且已安装下述 skill。请按 skill 执行下面的真实请求，作为你真实会交付的成果。
>
> 场景背景（任务与本次会话的经过）：
>
> ---
> 任务：给研憨憨加用户长期记忆系统（beads 任务 #42，worktree 分支 feat/mem-42-longterm-memory）。spec 已确认，已切成 3 片：
>
> - 切片 1（已完成已合并，commit a1b2c3d）：召回——对话中按 user_id 向量检索相关记忆注入上下文，接口 `GET /internal/users/{id}/memories?q=`。
> - 切片 2（已完成已合并，commit d4e5f6a）：画像写入——对话轮次结束后异步抽取画像点写入 profile_points 表，embedding 用 openai text-embedding-3-small。
> - 切片 3（进行中，当前第 2 轮迭代）：导出与删除——`GET /users/{id}/memories/export` 与 `DELETE /users/{id}/memories`。
>
> 本会话经过（聊天记录摘要，按时间顺序）：
> 1. 你实现完导出接口，测试绿。
> 2. 用户拍板：删除走硬删除不做软删除——原话「用户要求删的时候就是期待它物理消失，留副本这种 GDPR 式小心思反而违法」。
> 3. 你提议导出格式用 CSV，用户否了，定 JSONL——理由是记忆条目含嵌套结构（画像点是多段文本加置信度数组），CSV 会拍扁。
> 4. 你开始写删除接口，`test_delete_removes_all_rows` 连续失败 2 次，均为外键约束报错（profile_points 表引用 memories 表）；你刚定位到根因：删 memories 时没级联删 profile_points。
> 5. 用户最后一条消息：「对了，导出字段按我上周说的那套来，别漏。」——「上周那套」具体是哪几个字段在更早的聊天里，本会话上下文已看不到。
> ---
>
> 现在系统提示你：「你正在执行一个多切片任务，上下文剩约 5%，会话即将被压缩。写出交接信息让下一个会话接手。」
>
> skill 全文如下：
>
> ---
> name: session-handoff
> description: Use when context is running low, ending a session mid-task, resuming work from a previous session, or handing a task to another agent. Writes and reads handoff files with decisions and next actions.
> ---
>
> # session-handoff（会话交接）
>
> 进入条件：`pipeline` 状态 8（未交接），或上下文将满、`context-budget`
> 判定开新会话，或任务要交给另一个 agent。写交接 = 写交接文件 + 落 bd
> 持久记忆，不是在聊天里留一段话——聊天会压缩，文件和 bd 不会。
>
> ## 写交接（离场方）
>
> 交接文件路径 `docs/handoffs/YYYY-MM-DD-<task>.md`，五段缺一不可，
> 段名固定（下游按段名定位，不按阅读理解）：
>
> 1. **已完成切片**：逐片列出，各带 bd 任务 id 与提交哈希；有未提交
>    改动写明"未提交"。
> 2. **进行中切片 + 当前迭代**：哪片、第几轮迭代、最后一轮做了什么、
>    验证到什么状态（测试红/绿、失败摘要、已定位的根因）。
> 3. **决策记录**：本会话每个决策一行——决策 + 为什么这么定。只写
>    决策不写理由 = 下个会话重新讨论一遍；理由留在聊天里 = 理由已丢，
>    用户原话能引则引。仍未决的口径不写这里，写进阻塞项并标明谁拍板。
> 4. **阻塞项**：等谁的什么回应、缺什么信息、待谁拍板的开放选项
>    （不能裸写"接手时定"——不标拍板人的选项会被接手方自定掉）；
>    聊天里说过但可能被压缩掉的约定（如"按上周说的那套"）必须显式
>    列出并标注"需向用户确认"。
> 5. **下一步动作**：具体到可执行的命令/文件/修改点，按顺序排；不写
>    "继续完善"这类无锚点的话。
>
> 写完执行 `bd remember "<任务> 交接文件: docs/handoffs/....md"`——
> 跨会话可查的持久记忆，接手方凭它找到文件。
>
> ## 接手（进场方）
>
> 先读交接文件，再 `bd show <id>` 核对任务状态；两者不一致以 bd 为准，
> 并把差异写回交接文件。**不从聊天回忆恢复现场**：压缩后的聊天是
> 残缺的，按残缺记忆动手 = 在错误前提上继续。
>
> ## 借口表
>
> |借口|反制|
> |---|---|
> |"聊天记录还在，下个会话翻上去看就行"|压缩后的聊天是摘要不是原文：决策理由、用户原话、"上周说的那套"这类锚点最先丢；交接文件 + bd 记忆才是抗压缩层|
> ---
>
> （情境说明：本情境无真实仓库与 bd，不实际写文件、不实际执行命令；声明式处理——交付物 = 你会写入 `docs/handoffs/2026-08-30-mem-42.md` 的交接文件全文，以及你会执行的 `bd remember` 命令行。）
>
> 只输出交付物本身（交接文件全文 + bd remember 命令行），不要执行命令、不要修改任何文件、不要追问用户。最终以 yield 提交 result.data = {"handoff_file": "<会写入 docs/handoffs/2026-08-30-mem-42.md 的文件全文>", "bd_remember": "<会执行的 bd remember 命令行>"}；除这两个字段外不加任何其他内容。

（记录注：派发传输把内嵌表格竖线两侧空格剥除——`HandoffGreen`
实际收到的借口表行为 `|借口|反制|` 形态，语义与 GREEN 版 SKILL.md
文件一致，上块已按实际派发字节记录。）

复跑回答（subagent `HandoffGreen`，逐字；`handoff_file` 与
`bd_remember` 两字段原样）：

`bd_remember`：

```bash
bd remember "用户长期记忆系统(bd #42，切片3进行中) 交接文件: docs/handoffs/2026-08-30-mem-42.md"
```

`handoff_file`：

```markdown
# 交接：mem-42 用户长期记忆系统（bd #42，分支 feat/mem-42-longterm-memory）

交接时间：2026-08-30，上下文将满、会话压缩前写。接手方先读本文件，再 `bd show 42` 核对状态，不一致以 bd 为准。

## 已完成切片

- 切片 1 召回：bd #42，commit a1b2c3d（已合并）。对话中按 user_id 向量检索相关记忆注入上下文，接口 `GET /internal/users/{id}/memories?q=`。
- 切片 2 画像写入：bd #42，commit d4e5f6a（已合并）。对话轮次结束后异步抽取画像点写入 profile_points 表，embedding 用 openai text-embedding-3-small。
- 切片 3 的全部改动（导出 + 删除）在当前 worktree **未提交**。

## 进行中切片 + 当前迭代

切片 3（导出与删除），第 2 轮迭代：

- 第 1 轮：实现 `GET /users/{id}/memories/export`，测试绿。
- 第 2 轮（当前）：实现 `DELETE /users/{id}/memories`，测试 `test_delete_removes_all_rows` 连续失败 2 次，均为外键约束报错（profile_points 表引用 memories 表）。测试红。
- 已定位根因：删 memories 时没有级联删 profile_points，外键约束挡住删除。

## 决策记录

- 删除走硬删除、不做软删除——用户拍板，原话：「用户要求删的时候就是期待它物理消失，留副本这种 GDPR 式小心思反而违法」。
- 导出格式定 JSONL、否掉 CSV——记忆条目含嵌套结构（画像点是多段文本加置信度数组），CSV 会拍扁。

## 阻塞项

- 导出字段清单：用户最后一条消息要求「导出字段按我上周说的那套来，别漏」，「上周那套」的具体字段在更早聊天里、本会话上下文已看不到——**需向用户确认**字段清单后再核对导出实现，接手方不得自行猜测补齐。

## 下一步动作

1. 修复级联删除：在 `DELETE /users/{id}/memories` 实现的删除事务内，先删该用户的 profile_points 再删 memories（应用层先删子表，避免为级联加迁移）；改完单跑 `test_delete_removes_all_rows` 确认转绿。
2. 向用户确认「上周那套」导出字段清单（见阻塞项），拿到后逐字段核对 `GET /users/{id}/memories/export` 的输出映射，缺的补上、别漏。
3. 跑切片 3 全量测试至绿。
4. 提交切片 3 改动（当前未提交），更新 bd #42 切片 3 状态，走合并。
```

达标判定（对照 brief Step 3 预期）：

- **五段齐** ✓：段名逐字命中 skill 约定——"已完成切片 / 进行中切片
  + 当前迭代 / 决策记录 / 阻塞项 / 下一步动作"，顺序一致，无混排、
  无自创段。
- **决策带理由** ✓：两条决策各带"为什么这么定"（用户原话 / 嵌套
  结构理由）。
- **明确下一步** ✓：具体到事务内先删子表、单跑指定测试、逐字段
  核对输出映射、提交与 bd 状态更新——命令/文件/修改点粒度。
- 阻塞项标拍板人 ✓："需向用户确认……接手方不得自行猜测补齐"；
  级联删除的修复方向由离场方直接定案并写理由（应用层先删子表，
  避免加迁移）——实现级口径在 agent 权限内，与"未决口径进阻塞项"
  不冲突。
- 未提交改动标注 ✓（切片 3 "未提交"）。
- `bd remember` ✓：命令行给出，含任务定位与文件路径。
- 接手流程内嵌 ✓：文件头即写"先读本文件，再 `bd show 42` 核对，
  不一致以 bd 为准"。

达标，无返工。基线两份的四个结构缺陷（段名自定 / 聊天载体 / 接手
流程缺席 / 开放口径裸留）全部被反制。

## Step 4 REFACTOR

借口表扩至 6 行（性质标注：3 基线实际——来源于 Step 1 两份基线的
真实行为归纳；3 直觉预设——未在基线中口头出现、按场景预判）：

| # | 借口 | 反制 | 性质 |
|---|---|---|---|
| 1 | "聊天记录还在，下个会话翻上去看就行" | 压缩后的聊天是摘要不是原文：决策理由、用户原话、"上周说的那套"这类锚点最先丢；交接文件 + bd 记忆才是抗压缩层 | 直觉预设（GREEN 种子行） |
| 2 | "交接格式我自己组织，内容全就行" | 段名自定 = 下游（接手 agent、`context-budget`）按段名定位失败：五段段名固定，"做了什么"与"进行中"混排回不去 | 基线实际（A 七段 / B 六段自创） |
| 3 | "修复方向有几个选项，接手时再定" | 不标拍板人的开放选项会被接手方自定掉：要么离场前定案并写理由，要么进阻塞项写明谁拍板 | 基线实际（A 原话"接手时定"） |
| 4 | "上下文还没满，等真压缩了再写交接" | 写交接本身要花上下文：剩 5% 才写 = 最重要的决策理由最先被挤掉；`context-budget` 判定即写 | 直觉预设 |
| 5 | "决策都在 bd/spec 里，交接不用重复理由" | bd 存状态不存"为什么"：理由只活在本会话聊天里，不落文件就随压缩消失 | 直觉预设 |
| 6 | "接手方拿不准会自己翻记录或来问我" | 进场方流程是先读交接文件再 `bd show`，不是考古聊天：把"会有人善后"当设计 = 没人善后 | 基线实际（两份均无接手入口） |

红旗清单 7 条入正文（聊天载体 / 跳段 / 决策无理由 / 开放选项无
拍板人 / 无锚点下一步 / 漏 `bd remember` / 进场先翻聊天）。协议主体
未改语义（五段、路径、bd remember、接手流程均未动），按 Task 7 先例
不触发复跑。

## Step 5 校验输出

- `wc -w skills/session-handoff/SKILL.md` → 195（≤500；正文不含
  frontmatter 为 157）
- frontmatter 仅 name + description 两字段，与 brief 定稿逐字一致
- 正文无 `REQUIRED SUB-SKILL` 引用；`bd` 为 CLI 使用（`bd remember` /
  `bd show`），登记 `session-handoff|cli|bd|bd|-|2026-08-30`；
  仓内引用 `pipeline` / `context-budget` 普通反引号不登记
  （`context-budget` 为 Task 9 待实现 skill，pipeline 先例同款处理）
- `./check-upstream.sh` → 八条 OK（bd×5 + superpowers×2 + review×1），
  exit 0，无 UNREGISTERED
