---
name: grill-alignment
description: Use when requirements are ambiguous, the user says "just build it" about an underspecified feature, or before writing any spec. Interviews the user until every decision point has an owner.
---

# grill-alignment（逼问对齐）

进入条件：需求存在未定决策点 (decision point)。`pipeline` 状态 2 指向本 skill。

## 协议

1. **先列决策点清单 (decision checklist)**：扫描五类维度找决策点——数据来源 /
   口径与算法 / 交互形式 / 范围边界 / 失败兜底 (fallback)。每项写成问题 +
   2–4 个候选选项（可自填）。清单先给用户过目补漏，再开问。
2. **一次一问 (one question at a time)**：每轮只问一个问题。禁止一次抛出
   全部问题轰炸。
3. **每项决策必须有主 (owned)**：结论只能来自用户勾选或亲口指定。禁止替
   用户作答——用户说"你定"不算答案：标出推荐项让用户勾选，勾了才算有主。
4. **催促应对**："别问了直接做"是压力信号，不是免问牌。应对：把剩余待决项
   压成一张批量勾选表 (batch checkbox)，推荐项预标，一次发出让用户勾完；
   仍不勾的项回到一次一问。禁止"带假设开工、事后纠错"。
5. **终止条件**：清单每项都有主。达成前不出 spec、不写代码。
6. **产出决策记录 (decision record)**：落盘
   `docs/superpowers/specs/YYYY-MM-DD-<topic>-decisions.md`，每行 =
   决策点 | 结论 | 出处（用户原话或勾选记录）。`slicing-tickets` 与 spec
   环节消费此文件。

## 借口表

| 借口 | 反制 |
|---|---|
| "用户催了就别问了" | 批量勾选比返工快：30 秒勾完 vs 做错方向重做 |
| "先按合理假设做，用户事后纠正" | 假设冒充不了决策：记录里"出处"一栏写不出用户原话就是没主 |
| "选项太明显，不用问了" | 越显然越便宜勾：预标推荐项，一键确认 |
| "问太多用户会烦" | 烦的是轰炸不是提问：一次一问 + 批量勾选表正是解药 |
| "逐题问太慢，用户在催" | 跳过清单过目直接发批量勾选表；仍不勾的项才回一次一问 |

## 红旗（出现即停）

- 开始写"假设如下"并开工——停，回到批量勾选表。
- spec 或代码里出现清单外的自定决策——停，补问并补登记。
- 决策记录任一行"出处"不是用户原话或勾选记录——该项无主，重问。
