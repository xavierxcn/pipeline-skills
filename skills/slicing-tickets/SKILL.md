---
name: slicing-tickets
description: Use when breaking a spec into executable tickets, preparing work for an AFK agent, or when a task is too large for one session. Produces vertical slices with acceptance criteria and HITL/AFK labels.
---

# slicing-tickets（切片分类）

进入条件：spec 与决策记录 (decision record) 已落盘。`pipeline` 状态 4 指向
本 skill。spec 里还有未定决策点 → 不进本环，先回 `grill-alignment`；禁止
自带"前置假设"开工。

## 协议

1. **只切垂直切片 (vertical slice)**：每片穿透全部技术层（入口→逻辑→
   存储），交付一段用户可感知、可独立演示的行为。禁止按技术层切——
   "先做存储层""再做 API""最后统一写测试/文档"是铺地板不是盖房子：
   没有一片能提前验收，返工与等待全部后置。
2. **每片必含五字段**，缺一不可交付：
   - 标题：动词短语，说清用户得到什么；
   - 垂直范围：本片覆盖哪条用户路径、穿透到哪层，并枚举到文件/
     目录粒度（如 `app/reply.py`、`tests/`）——下游 `afk-loop` 据此
     清单判定"范围外文件"；
   - 验收标准 (acceptance criteria)：可执行判定的语句——执行什么操作/
     命令、观察到什么结果即算通过；"单测通过"不是验收标准；
   - `HITL` 或 `AFK` 标注 + 一句理由；
   - 依赖的前置切片（无则写"无"）。
3. **HITL 判定规则**：涉计费口径 / 鉴权 / 数据删除 / 对外契约（API 语义、
   公开数据格式）→ 必 HITL；纯新增且验收可机械判定 → 可 AFK；拿不准 →
   按 HITL 处理。
4. **依赖排序 (dependency ordering)**：依赖只能指向已可独立验证的前置片；
   禁止为共享基建（存储层、通用工具库）单独立片。按可开工顺序输出，
   可并行的片标注并行。
5. **逐片落库**：每片一条 `bd create`，五字段全部写入任务描述（验收标准
   逐条照抄）。清单与 beads 不一致即未完成。下游 `afk-loop` 与
   `dual-review` 逐片消费这些字段。

## 借口表

| 借口 | 反制 |
|---|---|
| "先把存储层做好，上层功能才有地基" | 铺完地板没有一间房能住：第一片就要能跑通一条用户路径 |
| "验收写'单测通过'就够具体了" | 单测通过说不出用户得到什么：验收 = 执行什么、观察到什么 |
| "E2E 和文档放最后一片收尾" | 收尾片存在 = 前面每片都没真正验收过；端到端验证拆进各片验收标准 |
| "细节决策按默认假设做，可推翻" | 可推翻 ≠ 有主：未定决策点回 `grill-alignment`，不带假设切片 |
| "HITL/AFK 到执行时再定" | 下游 `afk-loop`/`dual-review` 逐片消费标注：清单不标 = 分流瘫痪 |

## 红旗（出现即停）

- 清单里出现"存储层/基建/API 层"或"收尾测试+文档"式独立片——停，重切
  垂直。
- 任一片缺五字段之一（验收标准不可执行、标注无理由均算缺）——清单不可
  交付。
- 删除 / 计费 / 鉴权 / 对外契约片被标 AFK——停，改 HITL。
- 拿不准某片 HITL 还是 AFK——按 HITL 处理，不猜。
