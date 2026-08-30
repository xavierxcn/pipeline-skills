---
name: dual-review
description: Use when reviewing a diff before merging, when tests pass but you need to verify the change delivers what the spec promised, or when a ticket is ready to land. Reviews against both spec acceptance criteria and project standards.
---

# dual-review（双轴审查）

进入条件：切片实现完毕，diff 与切片验收标准（`slicing-tickets` 五字段）
在场。`pipeline` 状态 6 指向本 skill。两轴都跑完才出结论；只看测试
结果 = 未开始审查。

## Spec 轴（先跑，优先）

逐条对照切片验收标准。**测试绿不是证据**：测试通过只证明写下的
断言过了，不证明 spec 要的东西在——断言没写的行为照样全绿。每条
标准必须在 diff/代码里找到兑现位置，写不出证据即未兑现。输出判定表：

| 验收标准 | 判定 | 证据 |
|---|---|---|
| （逐条照抄切片字段） | 兑现 / 未兑现 | 文件:行号 + 一句引用 |

任一条未兑现 → 结论已定 REWORK；Standards 轴照跑，返工清单一并给。

## Standards 轴

对照项目 `AGENTS.md`（无则读仓库根部的项目约定文件）逐条核对 diff，
违规输出清单：规则 | 违规位置 | 证据行号。没读约定文件就写"无违规"
= 空轴，不算审查。

## 结构扫描（委托，不自己造）

SQL 注入、信任边界、并发、资源泄漏等结构性问题扫描委托上游：
**REQUIRED SUB-SKILL:** Use review
其结论并入 Standards 轴违规清单。本 skill 只做"承诺兑现"判定，不在
正文里重复结构扫描。

## 结论

仅两态，无第三态（没有"有条件通过""修完即可合"）：

- `LAND`：Spec 轴逐条兑现 + Standards 轴无违规（含 review 无未决
  CRITICAL）。
- `REWORK`：其余一切。附返工清单：未兑现条 + 违规条，各带证据行号。

## 借口表

| 借口 | 反制 |
|---|---|
| "测试全绿，说明 spec 兑现了" | 测试绿只证明断言过了：断言没写的缺口照样绿，Spec 轴逐条找行号证据 |
| "绿测试已证明这几条达成，只查没测的" | Spec 轴不预支测试结果：每条都要行号证据，"看起来显然没问题"的条也要 |
| "这条标准实现里隐含满足了" | "隐含满足"写不出行号：判定表证据栏空 = 该条未兑现 |
| "结论写'暂不合并，修完 X 即可合'更友好" | 条件式合并把验收标准降级成建议：返工就写 REWORK，修完重审再说 LAND |
| "结构问题我顺带扫了，省一次调用" | 结构扫描是 `review` 的活：自己扫 = 轴分工混乱、口径漂移，结论并入 Standards 轴即可 |
| "项目没什么成文约定，Standards 轴略过" | 没读约定文件就"无违规" = 空轴：读完再判；真没有成文约定也要写明已读、零规则 |

## 红旗（出现即停）

- 正在写结论而 Spec 轴判定表还没填——顺序反了，先逐条判定。
- 判定表证据栏是"测试通过"/"应已覆盖"而非文件:行号——不是证据，
  该条按未兑现处理。
- 结论出现 LAND/REWORK 之外的说法（"暂不合并""有条件通过"）——
  收回到两态。
- 没读项目约定文件就写 Standards 轴"无违规"——空轴，回去读。
- 未委托 `review` 做结构扫描就出 LAND——结构环节缺席。
- "这条验收标准太细，REWORK 太重"——能被"太重"绕过的不是验收
  标准：未兑现即 REWORK。
