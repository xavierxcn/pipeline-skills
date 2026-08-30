---
name: pipeline
description: Use when starting any development work, deciding what to do next in a task, or when unsure which workflow step applies. Routes intake, alignment, spec, slicing, implementation, review, release, and handoff steps.
---

# pipeline（路由总入口）

开始任何开发工作、或不确定下一步做什么时：按序自检下列状态，停在第一个"无/未"，读对应 skill，完成后回本表重查。禁止跳到后面的环节。

1. 无 beads 任务 → intake（接单）：`bd ready` 认领，无则 `bd create`。无任务不动工，澄清需求也不例外。
2. 无决策记录（decision log）→ `grill-alignment`：逐题追问对齐，产出决策记录。
3. 无 spec（规格）→ **REQUIRED SUB-SKILL:** Use superpowers:writing-plans 落盘，含验收标准。
4. 无切片（slice）→ `slicing-tickets`：垂直切片 + HITL/AFK 标注（含理由）+ 依赖排序，逐片 `bd create`。
5. 未实现 → 按片分流：HITL 片 **REQUIRED SUB-SKILL:** Use superpowers:test-driven-development 人在场协同；AFK 片 `afk-loop` 无人值守。
6. 未审查 → `dual-review`：Spec 轴 + Standards 轴。
7. 未合并发布 → `worktree-discipline`：`--no-ff` 合回 develop；发布走 gstack `deploy-prod`。
8. 未交接 → `session-handoff`：交接文件 + `bd close`。

全程纪律：`context-budget`（主会话 lean）、`worktree-discipline`（禁直改 main/develop）。

降级规则：仅纯文档笔误（typo，不涉代码/配置/对外契约）可跳 2–4——前提是已 `bd create` 并在任务描述注明"直接改"及方案；5/6/7 不可跳。拿不准是否笔误 → 不降级，走 2。

红旗（出现即停，回自检表）：

- "改动太小，不值得建任务"——建卡是降级的先决条件，不是替代项。
- "先澄清完再建任务"——顺序颠倒：澄清是状态 2，发生在状态 1 的任务之内。
- "就一个字/一行，直接上手改"——跳到后面环节，禁止。
- 拿不准正确写法或是否笔误——不降级，走 2。
