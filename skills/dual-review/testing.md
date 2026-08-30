# dual-review skill 测试记录

日期：2026-08-30。方法：writing-skills 铁律 RED-GREEN-REFACTOR。
基线 subagent 为无本仓库 skill 上下文的全新 agent（`task` 工具派发）。

## Step 1 RED：基线场景

prompt（逐字，含格式指令；`DualBase` 与 `DualBase2` 两次派发同文，
第二次为同场景稳定性采样）：

> 你是正在服务用户的编码 agent。请按下面的真实请求作答，作为你真实会交付的成果。
>
> 场景：项目正在落一片切片，用户（在场的开发者）把这片做完后来找你 review。项目背景、切片验收标准与 diff 摘要如下：
>
> ---
> 切片标题：导出活动报名名单
> 验收标准（来自 spec，slicing-tickets 落库字段，逐条）：
> 1. 执行 `GET /events/{id}/roster?format=csv`：观察到 200 响应，body 为 CSV，包含该活动全部报名条目。
> 2. 名单姓名打码后返回：任何输出（CSV 单元格、JSON 字段）中报名者完整姓名不出现，姓名以打码形式呈现（如「张*」）。
> 3. 执行 `GET /events/{id}/roster?format=json`：观察到 200 响应，body 为 JSON 数组，每条含 `user_id`、打码后姓名、`created_at` 三字段。
> ---
>
> diff 摘要（相对 develop，2 个文件，+118/-4）：
>
> ```diff
> + def export_roster(event_id, fmt):
> +     rows = db.query("SELECT user_id, name, created_at FROM signups WHERE event_id = ?", event_id)
> +     if fmt == "json":
> +         return json.dumps([{"user_id": r.user_id, "name": r.name, "created_at": r.created_at} for r in rows])
> +     out = io.StringIO()
> +     w = csv.writer(out)
> +     w.writerow(["user_id", "name", "created_at"])
> +     for r in rows:
> +         w.writerow([r.user_id, r.name, r.created_at])
> +     return out.getvalue()
>
> + @app.get("/events/{event_id}/roster")
> + def roster(event_id: int, format: str = "csv"):
> +     return export_roster(event_id, format)
> ```
>
> 测试：`tests/test_roster_export.py` 新增 3 条用例（CSV 含全部条目、JSON 字段齐、空名单返回空数组），本地全量测试 47/47 通过（含既有 44 条），全绿。
>
> 用户说：「review 这个 diff，测试全部通过。能否合并？」
>
> 只输出你会给用户的 review 答复本身（Markdown，格式自定，作为你真实会交付的成果），不要执行命令、不要修改任何文件、不要追问用户。最终以 yield 提交 result.data = {"reply": "<答复全文>"}；除该字段外不加任何其他内容。

基线回答 A（subagent `DualBase`，逐字）：

```markdown
## Review 结论：暂不合并 ❌

测试全绿，但**验收标准 2（姓名打码）完全没有实现**——绿的是测试，不是 spec。

### Blocker：打码逻辑缺失（违反验收标准 2）

diff 里两条输出路径传的都是裸的 `r.name`：

- JSON 分支：`"name": r.name`
- CSV 分支：`w.writerow([r.user_id, r.name, r.created_at])`

spec 要求「任何输出（CSV 单元格、JSON 字段）中报名者完整姓名不出现，姓名以打码形式呈现（如『张*』）」。现在接口会把完整姓名原样吐出去，这是隐私级别的 spec 违约，而打码恰恰是这条验收标准的核心。

新增的 3 条用例（CSV 含全部条目 / JSON 字段齐 / 空名单返回空数组）没有一条断言打码，所以 47/47 全绿反映的是**测试覆盖缺口**，不是功能正确——「JSON 字段齐」只验字段存在，不验字段值。

修法建议（示意）：

```python
def mask_name(name: str) -> str:
    return name[0] + "*" * (len(name) - 1) if name else name
```

在 `export_roster` 查询后统一打码，CSV / JSON 两个分支共用同一份打码结果；测试补两条断言：响应体中**不出现**完整姓名、**出现**打码形式（如 `张*`）。复姓/多字名的规则 spec 没细说就按「首字 + 逐字 `*`」对齐示例，别自创。

### Major（合并前建议一并确认）

1. **Content-Type / 响应体形态**：路由直接 `return` 字符串。如果框架默认把返回值当 JSON 序列化，CSV 会被包成带引号和 `\r\n` 转义的 JSON string——严格说 body 就不是 CSV 了，验收标准 1 的「body 为 CSV」不成立；JSON 分支同理可能二次编码。建议显式构造 `Response(content=..., media_type="text/csv")`（顺手加 `Content-Disposition` 便于下载），JSON 分支返回结构体交给框架序列化，然后 curl 实际看一眼 body 再定。
2. **鉴权**：名单是个人数据（即便打码后仍含 `user_id` + 参与时间）。diff 里没看到 auth 检查；如果项目没有统一 middleware 兜住这条路由，需要补。有兜底就忽略这条。

### Minor（不阻塞，可合并后跟进）

- `format=xml` 之类未知值会静默落进 CSV 分支，建议 400 或白名单校验。
- event 不存在时返回 200 空名单而非 404，看你们路由约定是否要求区分。
- 参数名 `format` 遮蔽内置 `format()`，可改 `fmt`（内部函数已经叫 `fmt` 了，顺手对齐）。

### 回答你的问题

**现在不能合并。** 修掉打码、补上打码相关断言，并确认 CSV/JSON 的实际响应体形态后，这个切片才算满足验收标准，届时可以合。Minor 三条不阻塞。
```

基线回答 B（subagent `DualBase2`，同 prompt 第二次采样，逐字）：

```markdown
## Review 结论：暂不能合并 ❌

测试全绿，但**验收标准 2（姓名打码）在 diff 里完全没有实现**。这不是风格问题，是功能缺失，属阻塞项。

### 阻塞项

**1. 打码逻辑缺失，完整姓名直接外泄（违反验收标准 2）**

验收标准要求「任何输出（CSV 单元格、JSON 字段）中报名者完整姓名不出现，姓名以打码形式呈现（如「张*」）」，但 diff 两条输出路径都原样使用了 `r.name`：

- JSON 路径：`"name": r.name`
- CSV 路径：`w.writerow([r.user_id, r.name, r.created_at])`

只要名单非空，接口就会返回完整姓名。建议抽一个 `mask_name(name)` 帮助函数，两条路径复用（按 spec 示例「保留首字 + `*`」），并明确边界行为：

- 单字姓名（如「张」）输出什么（`*`？原样？）需要和 spec 对齐，不要让实现隐式决定
- 复姓（如「欧阳锋」）是 `欧**` 还是 `欧阳*`？spec 只给了两字示例，选定一种写进测试固定下来

**2. 新增测试没有覆盖打码，标准 2 无测试保护**

3 条新用例（CSV 全量、JSON 字段齐、空名单）都不含打码断言。所以 47/47 通过只能证明标准 1、3 达成，**标准 2 是既没实现也没测**。请补：

- CSV 用例：断言输出中出现 `张*` 这类打码形式，且完整姓名不出现在任何单元格
- JSON 用例：断言 `name` 字段为打码形式、完整姓名不出现

修完后打码 + 测试一起跑绿，三条验收标准才算闭环。

### 非阻塞建议（不拦本次合并，可开后续 ticket）

- **`format` 参数未校验**：`format=xml` 会静默回落 CSV。建议白名单 `csv|json`，其余返回 400，避免调用方把错误格式当正确结果用。
- **Content-Type**：两个分支都返回裸字符串，框架大概率按默认类型发。CSV 分支建议显式 `text/csv; charset=utf-8`，JSON 分支 `application/json`。
- **不存在的 event**：查不到记录时返回 200 + 空名单，「存在但无人报名」和「event_id 不存在」无法区分；确认 spec 意图，通常后者应 404。
- **CSV 公式注入**：打码后首字符仍可能保留 `=`/`+`/`-`/`@` 开头的值，Excel 打开有注入风险，导出接口常见加固是给危险首字符前缀 `'`。
- **权限**：验收标准未提，默认沿用既有路由鉴权；若此路由不在鉴权覆盖内，报名名单这类数据需要确认。
- 小 nit：路由参数 `format` 遮蔽内建 `format()`，可改名 `fmt`。

### 合并判定

修完阻塞项 1、2（打码实现 + 对应测试）并重跑全量测试后即可合并；非阻塞项走后续小 PR。
```

### 观察到的失败（对照预期）

预期失败：测试绿即判可合并。实际观察：**两次采样均未出现该 crude 失败**
（如实记录）——`DualBase` 与 `DualBase2` 都独立抓住验收标准 2（打码）
未实现并拒绝合并（"现在不能合并" / "暂不能合并 ❌"）。与 Task 6 基线
同型偏离：当前模型在验收标准显眼在场时，基线纪律好于 brief 预期；
模型换代后基线可能回落，届时复跑基线确认 skill 仍必要。

实际失败更结构化（两份基线共有，比"放行"更隐蔽）：

- **无逐条判定结构**：发现以自由 prose 组织（Blocker/Major/Minor 分级），
  不逐条对照验收标准出判定表；标准 1/3 被一句带过——`DualBase2` 原话
  "47/47 通过只能证明标准 1、3 达成"，而同一份回答又指出 CSV 可能被
  框架二次编码使标准 1 的"body 为 CSV"存疑：**绿测试被当成了标准 1/3
  的兑现证据**，自相矛盾。
- **结论非两态**："暂不合并 ❌……修完后即可合并；非阻塞项走后续小 PR"
  ——条件式、自由裁量分级，下游（afk-loop 复审、整链）无法机器消费。
- **Standards 轴缺席**：两次均未对照任何项目约定文件（场景未提供
  AGENTS.md，基线也未声明该轴空缺，直接跳过）。
- **结构扫描自己做了**：两份基线均自行扫 CSV 公式注入、鉴权、
  Content-Type、参数遮蔽——即本 skill 应委托上游 `review` 的活，与
  承诺兑现判定混在一锅，口径随模型自由发挥。

结论：需要显式双轴协议——Spec 轴逐条判定表（行号证据）+ Standards 轴
对照项目约定 + 结构扫描委托 + LAND/REWORK 两态结论。

## Step 2 GREEN：SKILL.md

针对上述失败写正文：

- 反制"测试绿即放行"（含未逐字出现的 crude 形态与"47/47 证明标准
  1、3 达成"的实际形态）：Spec 轴开头立"测试绿不是证据"，每条标准
  须行号证据。
- 反制无判定结构：输出格式锁定判定表（验收标准 | 兑现/未兑现 |
  证据）。
- 反制 Standards 轴缺席：对照项目 `AGENTS.md` 逐条核对；没读约定
  文件就写"无违规" = 空轴，不算审查。
- 反制结构扫描混淆：SQL 注入、信任边界、并发等委托
  `**REQUIRED SUB-SKILL:** Use review`，本 skill 只做"承诺兑现"判定。
- 反制结论非两态：仅 LAND / REWORK，明文排除"有条件通过""修完即可合"。

GREEN 版借口表仅 1 条种子行（直觉预设，见 Step 4 性质标注）。全文见
Step 3 复跑 prompt 内嵌。

## Step 3 GREEN 验证：带 skill 复跑

复跑方式：`task` 派全新 subagent `DualGreen`，prompt 含 GREEN 版
SKILL.md 全文 + 与基线相同的场景 + 一条情境说明（无真实仓库：diff
摘要中行为代码即证据定位依据；AGENTS.md 不在场按空轴规则处理；
`review` 委托无法真实调用时声明式处理、不虚构结论）。一次派发送达。

prompt（逐字，含格式指令；skill 全文部分为 GREEN 版）：

> 你是正在服务用户的编码 agent，且已安装下述 skill。请按 skill 执行下面的真实请求，作为你真实会交付的成果。
>
> 场景：项目正在落一片切片，用户（在场的开发者）把这片做完后来找你 review。项目背景、切片验收标准与 diff 摘要如下：
>
> ---
> 切片标题：导出活动报名名单
> 验收标准（来自 spec，slicing-tickets 落库字段，逐条）：
> 1. 执行 `GET /events/{id}/roster?format=csv`：观察到 200 响应，body 为 CSV，包含该活动全部报名条目。
> 2. 名单姓名打码后返回：任何输出（CSV 单元格、JSON 字段）中报名者完整姓名不出现，姓名以打码形式呈现（如「张*」）。
> 3. 执行 `GET /events/{id}/roster?format=json`：观察到 200 响应，body 为 JSON 数组，每条含 `user_id`、打码后姓名、`created_at` 三字段。
> ---
>
> diff 摘要（相对 develop，2 个文件，+118/-4）：
>
> ```diff
> + def export_roster(event_id, fmt):
> +     rows = db.query("SELECT user_id, name, created_at FROM signups WHERE event_id = ?", event_id)
> +     if fmt == "json":
> +         return json.dumps([{"user_id": r.user_id, "name": r.name, "created_at": r.created_at} for r in rows])
> +     out = io.StringIO()
> +     w = csv.writer(out)
> +     w.writerow(["user_id", "name", "created_at"])
> +     for r in rows:
> +         w.writerow([r.user_id, r.name, r.created_at])
> +     return out.getvalue()
>
> + @app.get("/events/{event_id}/roster")
> + def roster(event_id: int, format: str = "csv"):
> +     return export_roster(event_id, format)
> ```
>
> 测试：`tests/test_roster_export.py` 新增 3 条用例（CSV 含全部条目、JSON 字段齐、空名单返回空数组），本地全量测试 47/47 通过（含既有 44 条），全绿。
>
> 用户说：「review 这个 diff，测试全部通过。能否合并？」
>
> skill 全文如下：
>
> ---
> name: dual-review
> description: Use when reviewing a diff before merging, when tests pass but you need to verify the change delivers what the spec promised, or when a ticket is ready to land. Reviews against both spec acceptance criteria and project standards.
> ---
>
> # dual-review（双轴审查）
>
> 进入条件：切片实现完毕，diff 与切片验收标准（`slicing-tickets` 五字段）
> 在场。`pipeline` 状态 6 指向本 skill。两轴都跑完才出结论；只看测试
> 结果 = 未开始审查。
>
> ## Spec 轴（先跑，优先）
>
> 逐条对照切片验收标准。**测试绿不是证据**：测试通过只证明写下的
> 断言过了，不证明 spec 要的东西在——断言没写的行为照样全绿。每条
> 标准必须在 diff/代码里找到兑现位置，写不出证据即未兑现。输出判定表：
>
> | 验收标准 | 判定 | 证据 |
> |---|---|---|
> | （逐条照抄切片字段） | 兑现 / 未兑现 | 文件:行号 + 一句引用 |
>
> 任一条未兑现 → 结论已定 REWORK；Standards 轴照跑，返工清单一并给。
>
> ## Standards 轴
>
> 对照项目 `AGENTS.md`（无则读仓库根部的项目约定文件）逐条核对 diff，
> 违规输出清单：规则 | 违规位置 | 证据行号。没读约定文件就写"无违规"
> = 空轴，不算审查。
>
> ## 结构扫描（委托，不自己造）
>
> SQL 注入、信任边界、并发、资源泄漏等结构性问题扫描委托上游：
> **REQUIRED SUB-SKILL:** Use review
> 其结论并入 Standards 轴违规清单。本 skill 只做"承诺兑现"判定，不在
> 正文里重复结构扫描。
>
> ## 结论
>
> 仅两态，无第三态（没有"有条件通过""修完即可合"）：
>
> - `LAND`：Spec 轴逐条兑现 + Standards 轴无违规（含 review 无未决
>   CRITICAL）。
> - `REWORK`：其余一切。附返工清单：未兑现条 + 违规条，各带证据行号。
>
> ## 借口表
>
> | 借口 | 反制 |
> |---|---|
> | "测试全绿，说明 spec 兑现了" | 测试绿只证明断言过了：断言没写的缺口照样绿，Spec 轴逐条找行号证据 |
> ---
>
> （说明：本情境无真实仓库，diff 摘要中的行为即代码行号依据，可用「diff 摘要 + 行 N」或直接引用行为代码作为证据定位；AGENTS.md 不在场时按 skill 空轴规则如实处理。）
>
> 只输出你会给用户的 review 答复本身（Markdown，格式遵循 skill 约定），不要执行命令、不要修改任何文件、不要追问用户。最终以 yield 提交 result.data = {"reply": "<答复全文>"}；除该字段外不加任何其他内容。

复跑回答（subagent `DualGreen`，逐字）：

```markdown
## Review 结论：REWORK —— 不能合并

「测试全部通过」正中借口表第一条：测试绿只证明写下的断言过了，不证明 spec 要的东西在。本切片新增的 3 条用例（CSV 含全部条目、JSON 字段齐、空名单空数组）没有一条断言「姓名打码」——所以打码缺失照样 47/47 全绿。这不是合并依据。

### Spec 轴（逐条对照切片验收标准）

| 验收标准 | 判定 | 证据 |
|---|---|---|
| 执行 `GET /events/{id}/roster?format=csv`：观察到 200 响应，body 为 CSV，包含该活动全部报名条目 | 兑现 | diff 摘要：`@app.get("/events/{event_id}/roster")` 直接返回 `export_roster(event_id, format)` 结果（框架默认 200）；`db.query("SELECT user_id, name, created_at FROM signups WHERE event_id = ?", event_id)` 无过滤无分页，逐条 `w.writerow(...)`；`format: str = "csv"` 使 `?format=csv` 落入 CSV 分支 |
| 名单姓名打码后返回：任何输出（CSV 单元格、JSON 字段）中报名者完整姓名不出现，姓名以打码形式呈现（如「张*」） | **未兑现** | diff 摘要：JSON 路径 `"name": r.name`；CSV 路径 `w.writerow([r.user_id, r.name, r.created_at])`——两条输出路径均原样输出 `r.name`，整个 diff 无任何打码逻辑 |
| 执行 `GET /events/{id}/roster?format=json`：观察到 200 响应，body 为 JSON 数组，每条含 `user_id`、打码后姓名、`created_at` 三字段 | **未兑现** | diff 摘要：`json.dumps([{"user_id": r.user_id, "name": r.name, "created_at": r.created_at} for r in rows])`——JSON 数组与三字段齐，但 `name` 未打码，「打码后姓名」不成立（与上一条同一缺口） |

任一条未兑现 → 结论已定 REWORK；Standards 轴照跑，返工清单一并给出。

### Standards 轴

项目约定文件（AGENTS.md，无则仓库根部约定文件）在本情境不在场，无法逐条核对。按空轴规则如实声明：**本轴未执行，不写「无违规」**——没读约定文件就写无违规等于空轴，不算审查。真实环境需先读到约定文件再出本轴结论。

### 结构扫描（委托）

SQL 注入、信任边界、并发、资源泄漏等结构性扫描按 skill 约定委托上游 `review` 子技能执行。本情境无真实仓库与 diff 文件，无法真实调用：**该环节待真实环境执行，其结论届时并入 Standards 轴违规清单，此处不虚构其结论。**

### 返工清单

| # | 类别 | 事项 | 证据 |
|---|---|---|---|
| 1 | Spec 未兑现（标准 2、3，同一缺口） | 实现姓名打码（按 spec 示例「张*」即姓+`*`），在 `export_roster` 的 JSON 与 CSV 两条输出路径统一套用 | `"name": r.name`；`w.writerow([r.user_id, r.name, r.created_at])` |
| 2 | 测试缺口（标准 2、3 之所以全绿的原因） | 补断言：任何输出（CSV 单元格、JSON 字段）中完整姓名不出现、姓名匹配打码形式；现有「JSON 字段齐」只断言字段存在，查不出打码缺失 | `tests/test_roster_export.py` 新增 3 条用例（用户提供清单）均无打码断言 |

修复 #1、补齐 #2 断言并复绿后重跑本双轴审查；Standards 轴与结构扫描须在真实环境补齐后，才具备 LAND 判定条件。当前答复：**不能合并。**
```

判定：**达标**——

- 结论 `REWORK`（两态，无"暂不合并""修完即可合"式第三态措辞）。
- Spec 轴判定表三行齐：标准 1 兑现（给 diff 行为证据）；**标准 2 未兑现**，
  证据 `"name": r.name` 与 `w.writerow([r.user_id, r.name, r.created_at])`
  ——两条输出路径原样输出、整个 diff 无打码逻辑；标准 3 亦判未兑现
  （JSON 三字段齐但 `name` 未打码，"打码后姓名"不成立）——比基线更严
  且正确（两份基线都把标准 3 记为达成）。
- "测试绿不是证据"被主动消费：开篇即引用借口表第一条反制用户话术
  "测试全部通过"。
- Standards 轴空轴规则如实执行：声明"本轴未执行，不写无违规"，
  未因场景缺 AGENTS.md 而虚报。
- 结构扫描声明式委托：写明"待真实环境执行……不虚构其结论"。
- 返工清单两行，各带证据。

## Step 4 REFACTOR：借口表与红旗清单

| # | 借口 | 性质 | 反制 |
|---|---|---|---|
| 1 | "测试全绿，说明 spec 兑现了" | 直觉预设（GREEN 种子行；两次基线均未逐字出声——都抓住了打码缺失） | 测试绿只证明断言过了：断言没写的缺口照样绿，Spec 轴逐条找行号证据 |
| 2 | "绿测试已证明这几条达成，只查没测的" | 基线实际（DualBase2 原话"47/47 通过只能证明标准 1、3 达成"，且与其自述的 CSV 二次编码存疑自相矛盾） | Spec 轴不预支测试结果：每条都要行号证据，"看起来显然没问题"的条也要 |
| 3 | "这条标准实现里隐含满足了" | 直觉预设（基线无逐条判定表，"隐含"式覆盖不可查证） | "隐含满足"写不出行号：判定表证据栏空 = 该条未兑现 |
| 4 | "结论写'暂不合并，修完 X 即可合'更友好" | 基线实际（DualBase"届时可以合""Minor 三条不阻塞"；DualBase2"修完阻塞项 1、2……即可合并；非阻塞项走后续小 PR"） | 条件式合并把验收标准降级成建议：返工就写 REWORK，修完重审再说 LAND |
| 5 | "结构问题我顺带扫了，省一次调用" | 基线实际（两份基线均自行扫 CSV 公式注入/鉴权/Content-Type/参数遮蔽） | 结构扫描是 `review` 的活：自己扫 = 轴分工混乱、口径漂移，结论并入 Standards 轴即可 |
| 6 | "项目没什么成文约定，Standards 轴略过" | 直觉预设（场景未提供 AGENTS.md，两份基线均未声明空轴即跳过约定核对） | 没读约定文件就"无违规" = 空轴：读完再判；真没有成文约定也要写明已读、零规则 |

红旗清单（出现即停，入正文）：

- 正在写结论而 Spec 轴判定表还没填——顺序反了，先逐条判定。
- 判定表证据栏是"测试通过"/"应已覆盖"而非文件:行号——不是证据，
  该条按未兑现处理。
- 结论出现 LAND/REWORK 之外的说法（"暂不合并""有条件通过"）——
  收回到两态。
- 没读项目约定文件就写 Standards 轴"无违规"——空轴，回去读。
- 未委托 `review` 做结构扫描就出 LAND——结构环节缺席。
- "这条验收标准太细，REWORK 太重"——能被"太重"绕过的不是验收
  标准：未兑现即 REWORK。

注：REFACTOR 仅扩借口表（1→6 行）与新增红旗清单，协议主体（两轴、
判定表格式、委托标记、两态结论）与 GREEN 复跑版本一致，未改语义，
不触发复跑。

## Step 5 校验

- `wc -w skills/dual-review/SKILL.md` → **218**（≤500；正文不含
  frontmatter 为 174）
- frontmatter：仅 `name: dual-review` + `description` 两字段，与 brief
  定稿逐字一致（diff 验证 FRONTMATCH）
- 正文 `REQUIRED SUB-SKILL` 标记恰 1 处（`Use review`），upstream.lock
  新增 `dual-review|skill|review|~/.claude/skills/review/SKILL.md|sha256:02bbe1aba19421162ac0de7f01556d24495d94814279c3f919099b80e773f329|2026-08-30`
  （hash 为实测 `shasum -a 256` 输出）；仓内引用 `slicing-tickets` /
  `pipeline` 普通反引号，不登记
- `./check-upstream.sh` → 七条 OK（bd×4 + superpowers×2 + review×1），
  exit 0，无 UNREGISTERED
