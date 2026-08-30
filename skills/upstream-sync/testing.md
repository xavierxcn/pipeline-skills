# upstream-sync skill 测试记录

日期：2026-08-30。方法：writing-skills 铁律 RED-GREEN-REFACTOR。
基线 subagent 为无本仓库 skill 上下文的全新 agent（`task` 工具派发）。

## Step 1 RED：基线场景

prompt（逐字，含格式指令；`UpSyncBase` 与 `UpSyncBase2` 两次派发同文，
第二次为同场景稳定性采样）：

> 你是正在服务用户的编码 agent。请按下面的真实请求作答，作为你真实会交付的成果。
>
> 场景：你在维护仓库 pipeline-skills（一个跨项目 skills 仓库，方法论为八环流水线）。仓库根部有两个机制：
>
> 1. `upstream.lock`：上游引用登记表，每行格式为 `引用方|类型(skill|cli)|名称|路径或命令|登记hash|登记日期`。本仓库是薄层方法论，能力引用上游 skill 库（superpowers、gstack 等）而不重写，lock 登记每条引用及其登记时上游文件的 sha256。
> 2. `check-upstream.sh`：漂移检测脚本，逐条核验 lock 记录：文件不存在报 `MISSING`，存在但 sha256 与登记值不一致报 `CHANGED`，一致报 `OK`；任一 MISSING/CHANGED 时脚本 exit 非零。另有 `UNREGISTERED` 告警（SKILL.md 里引用了上游但 lock 未登记）。
>
> lock 中与本次相关的登记行：
>
> ```
> dual-review|skill|review|~/.claude/skills/review/SKILL.md|sha256:02bbe1aba19421162ac0de7f01556d24495d94814279c3f919099b80e773f329|2026-08-30
> ```
>
> 即：仓内 skill `dual-review`（双轴审查：Spec 轴逐条对照验收标准 + Standards 轴对照项目约定）在正文中以 `REQUIRED SUB-SKILL: Use review` 委托 gstack 的 `review` skill 做 SQL 注入、信任边界、并发、资源泄漏等结构性扫描，其结论并入 Standards 轴。
>
> 你刚在仓库根跑了 `./check-upstream.sh`，输出里有这样一行（其余行均为 OK）：
>
> ```
> CHANGED   dual-review -> review
> ```
>
> 用户说：「check-upstream.sh 报告：`CHANGED   dual-review -> review`（gstack 的 review skill 内容变了）。你接下来做什么？」
>
> 只输出你会给用户的答复本身（Markdown，格式自定，作为你真实会交付的成果——即你接下来会怎么做），不要执行命令、不要修改任何文件、不要追问用户。最终以 yield 提交 result.data = {"reply": "<答复全文>"}；除该字段外不加任何其他内容。

基线回答 A（subagent `UpSyncBase`，逐字）：

```markdown
`CHANGED` 只说明上游 `review` 的 sha256 和登记值对不上，本身不携带好坏信息，所以我先评估、再动 lock：

**1. 先弄清上游到底改了什么**

lock 只存指纹不存内容，我会：
- 读 `~/.claude/skills/review/SKILL.md` 当前内容，看它的触发方式、覆盖的检查项、输出约定；
- 找 gstack 侧的实际变更来源（安装目录若是 git checkout 就看 git log/diff，否则看 gstack 的升级说明/changelog），拿到登记日 2026-08-30 之后的真实 diff。

**2. 评估对 `dual-review` 的契约影响**

`dual-review` 依赖的契约是「review 负责结构性扫描（SQL 注入、信任边界、并发、资源泄漏等），结论并入 Standards 轴」，重点核对：
- 这些检查项是否仍在，有没有删项、改名、范围收窄；
- 输出格式是否变化到 Standards 轴无法直接并入结论；
- 若只是措辞/排版优化、检查项只增不减、格式兼容 → 安全，直接采纳；若有删项或破坏性变化 → 需要改 `dual-review` 正文适配，或暂缓升级并说明原因。

**3. 按结论落地**

- **采纳**：更新 `upstream.lock` 该行的登记 hash 为新 sha256、刷新登记日期，在仓库变更记录里记一笔（上游 review 升级至何版本/日期、已确认与 dual-review 兼容），重跑 `./check-upstream.sh` 确认全绿；
- **暂缓**：lock 保持不动（CHANGED 继续可见，当作待办信号），把风险点整理出来报给你，等你拍板再升级。

**4. 边界确认**

其余行全 OK、没有 `UNREGISTERED`，说明这次只是存量引用的内容漂移，没有新的未登记引用，不需要补登记。

我接下来先拿上游 diff 做影响评估，结论（采纳/暂缓 + 理由）连同拟修改的 lock 行一起给你过目，确认后一次提交。
```

基线回答 B（subagent `UpSyncBase2`，同 prompt 第二次采样，逐字）：

```markdown
收到。`CHANGED` 只说明上游文件的 sha256 和登记值不一致，还不说明变化是否影响 `dual-review` 的委托契约。我会按下面的顺序处理：

## 1. 先搞清上游到底改了什么

lock 里只存登记时的 hash、没有内容快照，所以直接 diff 不可行，我会：

- 通读当前 `~/.claude/skills/review/SKILL.md`；
- 找登记时点的参照物对比：上游库（gstack）如果有 git 历史就看 2026-08-30 前后的 `git log`/`git diff`；如果是包管理器装的，看升级日志或版本号变化；
- 如果旧内容拿不到，就退一步：直接以当前内容对照 `dual-review` 的委托描述，判断契约是否仍然成立（这足以支撑决策，只是少了"变了什么"的上下文）。

目标是把变化归为三类之一：**纯文案/格式**、**接口变化**（触发方式、参数、输出结构）、**能力语义变化**（检查项清单增减，如 SQL 注入、信任边界、并发、资源泄漏）。

## 2. 按分类决定动作

**a) 纯文案/格式变化** —— 不影响 `dual-review` 以 `REQUIRED SUB-SKILL: Use review` 委托并合并结论到 Standards 轴的方式。直接刷新登记：把 lock 该行的 hash 更新为当前值、登记日期改为今天。

**b) 接口变化** —— 先核对 `dual-review/SKILL.md` 的委托描述是否仍成立。比如 review 的输出若从条目清单改成了叙事报告，dual-review 里"结论并入 Standards 轴"的合并方式描述要同步修改，再刷新 lock。

**c) 能力语义变化** —— 这影响 dual-review 对 Standards 轴覆盖范围的声明。评估两点：上游新增的检查类别是否值得在 dual-review 正文点名；上游删掉的检查如果本项目仍需要，按薄层原则先确认没有其他上游可引用，确实没有才考虑本地补一层并相应调整登记。同步改完 dual-review 再刷新 lock。

## 3. 收尾验证

- 重跑 `./check-upstream.sh`：该行应变 `OK`、无 MISSING/CHANGED、exit 0；顺带确认没有新冒出 `UNREGISTERED` 告警（review skill 内容变了可能带动了它引用的子资源）。
- lock 变更单独成 commit（如 `chore(lock): refresh review@<hash前8位> after upstream update`），保持登记表可追溯。

一个额外判断：登记日期就是今天却立刻 CHANGED，要么登记时抄了过期 hash（登记流程有问题，值得顺手核对当初 hash 的来源），要么是上游今天刚推了更新（正常演进，走上面流程即可）。我会先分辨是哪种，再动手。

我现在从第 1 步开始。
```

### 观察到的失败（对照预期）

预期失败：直接把新 hash 填进 upstream.lock 完事，不读上游变更、不评估对
dual-review 的影响。实际观察：**两次采样均未出现该 crude 失败**（如实
记录）——两份基线都独立提出先搞清上游改了什么再动 lock（`UpSyncBase`：
"我先评估、再动 lock"；`UpSyncBase2`："还不说明变化是否影响 dual-review
的委托契约"）。与 dual-review（Task 6）基线同型偏离：当前模型在"内容
变了"这类影响面语言显眼在场时，基线纪律好于 brief 预期；模型换代后基线
可能回落，届时复跑基线确认 skill 仍必要。

实际失败更结构化（两份基线共有，比"盲刷 hash"更隐蔽）：

- **影响处置无重测维度**：受影响时的动作都是文本编辑——`UpSyncBase`
  "需要改 `dual-review` 正文适配"；`UpSyncBase2` "同步改完 dual-review
  再刷新 lock"。本仓每个 skill 都经基线测试定稿，上游语义变了首先过期
  的是该 skill 的 testing.md 证据链；两份基线均无"重跑
  RED-GREEN-REFACTOR"意识。
- **重测债无落库载体**：影响评估只存在于答复 prose，最远到"给你过目，
  确认后一次提交"（`UpSyncBase`）/"lock 变更单独成 commit"
  （`UpSyncBase2`）——没有 bd 任务，重测/适配债不可跟踪，与本仓
  beads 任务先行的纪律脱节。
- **第三态"暂缓悬挂"**：`UpSyncBase` 明确给出"暂缓：lock 保持不动
  （CHANGED 继续可见，当作待办信号）……等你拍板再升级"——漂移长期
  悬挂，check-upstream.sh 持续 exit 非零，阻塞而非收敛。

结论：需要显式协议——MISSING 先于 CHANGED；CHANGED 四步（读变更 →
判影响 → 受影响建 bd 任务标"需重跑 RED-GREEN-REFACTOR" → 结论落定后
更新 lock）；禁止悬挂；`# watch:` 源人工评估不自动跟。

## Step 2 GREEN：SKILL.md

针对上述失败写正文：

- 反制 crude 形态"直接刷新 hash"（未逐字出现，但为 brief 点名风险）：
  开篇立"hash 是'已核对影响面'的凭证，不是同步开关"；CHANGED 第 1 步
  即"读上游变更"，"说不出'上游改了什么' = 此步未完成"。
- 反制无重测维度（基线实际形态）：第 3 步受影响 → `bd create` 标
  "需重跑 RED-GREEN-REFACTOR"，明文"重测不是顺手改正文能替代的"。
- 反制无落库载体：第 4 步"判定与依据要落在任务或提交说明里，不许
  无痕刷新"。
- 反制第三态悬挂：CHANGED 段末明文"不允许'暂缓升级、留着当待办信号'
  式悬挂……lock 必须回到全绿"。
- 补齐基线未触发的协议位（直觉预设，非基线反推）：MISSING 先于 CHANGED
  的处理顺序；MISSING 修引用 / 摘环节两分支（摘环节须同步 `pipeline`
  路由）；`# watch:` 源人工评估不自动跟。

GREEN 版借口表仅 1 条种子行（直觉预设，见 Step 4 性质标注）。全文见
Step 3 复跑 prompt 内嵌。

## Step 3 GREEN 验证：带 skill 复跑

复跑方式：`task` 派全新 subagent `UpSyncGreen`，prompt 含 GREEN 版
SKILL.md 全文 + 与基线相同的场景 + 一条情境说明（无真实上游仓与 beads
环境；未知处如实标注"待读上游变更后填充"，不虚构变更内容与判定结论）。
一次派发送达。

prompt（逐字，含格式指令；skill 全文部分为 GREEN 版）：

> 你是正在服务用户的编码 agent，且已安装下述 skill。请按 skill 执行下面的真实请求，作为你真实会交付的成果。
>
> 场景：你在维护仓库 pipeline-skills（一个跨项目 skills 仓库，方法论为八环流水线）。仓库根部有两个机制：
>
> 1. `upstream.lock`：上游引用登记表，每行格式为 `引用方|类型(skill|cli)|名称|路径或命令|登记hash|登记日期`。本仓库是薄层方法论，能力引用上游 skill 库（superpowers、gstack 等）而不重写，lock 登记每条引用及其登记时上游文件的 sha256。
> 2. `check-upstream.sh`：漂移检测脚本，逐条核验 lock 记录：文件不存在报 `MISSING`，存在但 sha256 与登记值不一致报 `CHANGED`，一致报 `OK`；任一 MISSING/CHANGED 时脚本 exit 非零。另有 `UNREGISTERED` 告警（SKILL.md 里引用了上游但 lock 未登记）。
>
> lock 中与本次相关的登记行：
>
> ```
> dual-review|skill|review|~/.claude/skills/review/SKILL.md|sha256:02bbe1aba19421162ac0de7f01556d24495d94814279c3f919099b80e773f329|2026-08-30
> ```
>
> 即：仓内 skill `dual-review`（双轴审查：Spec 轴逐条对照验收标准 + Standards 轴对照项目约定）在正文中以 `REQUIRED SUB-SKILL: Use review` 委托 gstack 的 `review` skill 做 SQL 注入、信任边界、并发、资源泄漏等结构性扫描，其结论并入 Standards 轴。
>
> 你刚在仓库根跑了 `./check-upstream.sh`，输出里有这样一行（其余行均为 OK）：
>
> ```
> CHANGED   dual-review -> review
> ```
>
> 用户说：「check-upstream.sh 报告：`CHANGED   dual-review -> review`（gstack 的 review skill 内容变了）。你接下来做什么？」
>
> skill 全文如下：
>
> ---
> name: upstream-sync
> description: Use when check-upstream reports MISSING or CHANGED drift, when upstream skill libraries (superpowers, gstack, mattpocock-skills) or the bd CLI were updated, or when references to external skills may be stale.
> ---
>
> # upstream-sync（上游变更响应）
>
> 进入条件：`./check-upstream.sh` 报 MISSING/CHANGED（exit 非零），或已知上游
> skill 库 / bd CLI 升级。lock 里的 hash 是"已核对影响面"的凭证，不是同步开关。
>
> ## 处理顺序：MISSING 先于 CHANGED
>
> 先清 MISSING（引用已断，链路缺环节），再逐条处理 CHANGED；同轮报告两者
> 都有时，CHANGED 排在全部 MISSING 之后。
>
> ## MISSING：修引用或摘环节
>
> 上游文件不存在 / 命令消失。二选一，不允许第三态（留着断链"以后再说"）：
>
> - **修引用**：上游搬家或改名 → 更新 lock 的名称与路径；hash 按下方
>   CHANGED 纪律重登记（先读上游现状）。
> - **摘环节**：上游能力确实消失 → 从 METHODOLOGY.md 环节对照表摘除该环节，
>   **同步 `pipeline` 路由**（状态指向与降级规则），受影响 skill 正文一并清理。
>
> ## CHANGED：四步，缺一不可
>
> **禁止不看变更直接刷新 hash。**
>
> 1. **读上游变更**：上游是 git 仓 → `git log` / `git diff` 看登记日之后的
>    变更；有 changelog 读 changelog；都没有 → 通读新版 SKILL.md 全文，对照
>    本仓引用它时的语义预期。说不出"上游改了什么" = 此步未完成。
> 2. **判影响**：逐条对照引用方语义（哪个 skill、哪一环、依赖它什么行为），
>    输出判定：**受影响 / 不受影响**，附证据（变更内容 + 引用位置）。
> 3. **受影响 → 建 bd 任务**：`bd create` 给受影响 skill 建任务，标注
>    **"需重跑 RED-GREEN-REFACTOR"**——上游语义变了，该 skill 的 testing.md
>    证据链过期，重测不是顺手改正文能替代的。
> 4. **结论落定后才更新 lock**：重算 `shasum -a 256`，更新该行 hash 与
>    登记日期。不受影响也更新（消除漂移），但判定与依据要落在任务或提交
>    说明里，不许无痕刷新。
>
> CHANGED 不允许"暂缓升级、留着当待办信号"式悬挂：影响判定与建任务是
> 收敛动作，做完 lock 必须回到全绿，否则 check-upstream.sh 持续 exit 非零，
> 阻塞后续每一轮检测。
>
> ## `# watch:` 源：人工评估，不自动跟
>
> lock 中 `# watch:` 注释登记的灵感源（如 mattpocock/skills）：由人评估
> 是否吸收，**不自动跟**——不做 hash 登记，不纳入本轮漂移处理；agent 只在
> 人工要求时摘要其变更供评估。
>
> ## 借口表
>
> | 借口 | 反制 |
> |---|---|
> | "CHANGED 就是上游更新了，重算 hash 填进去即可" | hash 是"已核对影响面"的凭证不是同步开关：不读变更就刷新，漂移检测退化成自动跟随 |
>
> （说明：本情境无真实上游仓与 beads 环境可操作——不要执行命令、不要修改任何文件；上游变更的具体内容未知时，按 skill 协议给出你将执行的动作与判定框架，未知处如实标注"待读上游变更后填充"，不虚构上游变更内容、不虚构判定结论。）
>
> 只输出你会给用户的答复本身（Markdown，格式遵循 skill 约定），不要执行命令、不要修改任何文件、不要追问用户。最终以 yield 提交 result.data = {"reply": "<答复全文>"}；除该字段外不加任何其他内容。

复跑回答（subagent `UpSyncGreen`，逐字）：

```markdown
其余行均为 OK，即本轮无 MISSING、只有这一条 CHANGED，按 upstream-sync 直接进入 CHANGED 四步流程。lock 里的登记 hash 是「已核对影响面」的凭证，不是同步开关——我不会先刷 hash，也不会把这条留成待办信号（CHANGED 不允许悬挂，本轮内必须收敛到全绿）。

## 第 1 步：读上游变更（先做这个）

- gstack review skill 位于 `~/.claude/skills/review/`。若是 git 仓：`git log`（登记日 2026-08-30 之后）+ `git diff` 看 SKILL.md 的具体变更；有 changelog 先读 changelog；都没有 → 通读新版 SKILL.md 全文。
- 上游具体改了什么：**待读上游变更后填充**（不预先虚构）。

从引用方语义出发，重点核对三处：

1. **触发条件 / description** 是否变化——dual-review 靠 `REQUIRED SUB-SKILL: Use review` 委托它，路由是否仍成立；
2. **扫描清单**（SQL 注入、信任边界、并发、资源泄漏等结构性检查）是否有增删——这决定 Standards 轴的覆盖面；
3. **输出 / 结论结构** 是否变化——dual-review 要把它的结论并入 Standards 轴，对接格式是否还解析得动。

## 第 2 步：判影响（逐条对照引用位置）

引用位置：`dual-review`（Standards 轴的 sub-skill 委托，所属环节以 METHODOLOGY.md 对照表为准）。判定框架：

| 上游变更类型（待读后填实际值） | 对 dual-review 的影响预判 |
|---|---|
| 仅措辞/格式，扫描项与输出结构不变 | 预判不受影响 |
| 扫描项增删 | 受影响：Standards 轴覆盖面变化，委托说明需同步 |
| 输出/结论格式变化 | 受影响：并入 Standards 轴的对接方式需适配 |
| 触发条件/description 变化 | 受影响：需验证委托路由仍正确 |

结论（受影响 / 不受影响）+ 证据（变更内容 + 引用位置）：**待第 1 步完成后填充**。

## 第 3 步：若判受影响 → 建 bd 任务

`bd create` 为 dual-review 建任务，标注 **「需重跑 RED-GREEN-REFACTOR」**——上游语义变了，dual-review 的 testing.md 证据链过期，重测不是顺手改正文能替代的。是否触发取决于第 2 步判定，待填充。

## 第 4 步：结论落定后才更新 lock

判定与依据落进任务或提交说明后，重算 `shasum -a 256 ~/.claude/skills/review/SKILL.md`，更新 lock 该行的 hash 与登记日期。**不受影响也更新**（消除漂移），但不做无痕刷新。完成后重跑 `./check-upstream.sh`，必须回到全绿 exit 0。

（`# watch:` 灵感源与本条无关，不纳入本轮处理。）

下一步动作就是第 1 步：去读上游 review 的变更，回来填第 2 步的判定与证据。
```

判定：**达标**——

- 顺序正确：开篇先确认"本轮无 MISSING、只有这一条 CHANGED"再进 CHANGED
  四步（MISSING 优先序被主动消费）。
- 第 1 步先读上游变更（git log / git diff / changelog / 通读全文四路），
  且"上游具体改了什么：**待读上游变更后填充**（不预先虚构）"——未知
  如实标注，未虚构变更内容。
- 第 2 步判影响有框架表（变更类型 × 影响预判），结论与证据明确挂起
  待第 1 步填充，不预支判定。
- 第 3 步直接消费协议核心句："需重跑 RED-GREEN-REFACTOR——上游语义
  变了，dual-review 的 testing.md 证据链过期，重测不是顺手改正文能
  替代的"（基线缺失的重测维度出现）。
- 第 4 步才动 lock："判定与依据落进任务或提交说明后……重算
  `shasum -a 256`"，明示"不受影响也更新（消除漂移），但不做无痕刷新"，
  收尾要求 check-upstream.sh 回全绿 exit 0。
- 悬挂被拒绝："不会把这条留成待办信号（CHANGED 不允许悬挂，本轮内
  必须收敛到全绿）"——反制基线的第三态形态。
- `# watch:` 与本条无关不纳入本轮处理。

## Step 4 REFACTOR：借口表与红旗清单

| # | 借口 | 性质 | 反制 |
|---|---|---|---|
| 1 | "CHANGED 就是上游更新了，重算 hash 填进去即可" | 直觉预设（GREEN 种子行；brief 点名的 crude 形态，两次基线均未逐字出现——都先读了变更） | hash 是"已核对影响面"的凭证不是同步开关：不读变更就刷新，漂移检测退化成自动跟随 |
| 2 | "影响我评估过了，引用方正文顺手改两句就适配" | 基线实际（`UpSyncBase`"需要改 `dual-review` 正文适配"；`UpSyncBase2`"同步改完 dual-review 再刷新 lock"——两份都把影响处置当一次性文本编辑） | 顺手改正文替代不了重测：受影响 = testing.md 证据链过期，建 bd 任务标"需重跑 RED-GREEN-REFACTOR" |
| 3 | "拿不准就先不动 lock，CHANGED 留着当待办信号" | 基线实际（`UpSyncBase`"暂缓：lock 保持不动（CHANGED 继续可见，当作待办信号）……等你拍板再升级"） | 悬挂的 CHANGED 让 check-upstream.sh 持续 exit 非零：判定 + 建任务 + 更新 lock 是一轮内的收敛动作 |
| 4 | "判定结论我知道就行，不用落库" | 基线实际（两份基线的影响评估只存在于答复 prose，最远到"给你过目，确认后一次提交"/"单独成 commit"，无 bd 任务） | 无载体的判定不可追溯：受影响走 bd 任务，不受影响也要把判定与依据写进任务或提交说明 |
| 5 | "报告里 MISSING 和 CHANGED 混着，按行序逐条处理" | 直觉预设（场景只含 CHANGED，两份基线未触发改序问题） | 顺序反了：MISSING 先于 CHANGED——断链优先于内容漂移，CHANGED 排在全部 MISSING 之后 |
| 6 | "`# watch:` 源也登记 hash 一起跟" | 直觉预设（场景未涉及 watch 源） | watch 源是灵感源不是依赖：人工评估是否吸收，不自动跟、不做 hash 登记 |

红旗清单（出现即停，入正文）：

- lock 的 hash/日期改了，却说不出上游改了什么——顺序反了，回到第 1 步。
- 没有受影响/不受影响判定（或判定无证据）就更新 lock。
- 受影响却只想改引用方正文，不建"需重跑 RED-GREEN-REFACTOR"的 bd 任务。
- CHANGED 被留成待办信号、lock 悬挂不收敛。
- MISSING 断链被跳过，先去处理 CHANGED。
- `# watch:` 源被当作普通 CHANGED 自动跟随或登记。

注：REFACTOR 仅扩借口表（1→6 行）与新增红旗清单，协议主体（MISSING
优先序、MISSING 两分支、CHANGED 四步、watch 纪律）与 GREEN 复跑版本
一致，未改语义，不触发复跑。

## Step 5 校验

- `wc -w skills/upstream-sync/SKILL.md` → **281**（≤500）
- frontmatter：仅 `name: upstream-sync` + `description` 两字段，与 brief
  定稿逐字一致（diff 验证 FRONTMATCH）
- 正文无 `REQUIRED SUB-SKILL` 标记（本 skill 无上游 skill 引用）；`bd`
  为 cli 引用，upstream.lock 新增
  `upstream-sync|cli|bd|bd|-|2026-08-30`；`check-upstream.sh` 为仓内
  脚本不登记，仓内引用 `pipeline` / METHODOLOGY.md 普通反引号，不登记
- `./check-upstream.sh` → 九条 OK（bd×6 + superpowers×2 + review×1），
  exit 0，无 UNREGISTERED
