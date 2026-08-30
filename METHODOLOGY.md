# pipeline-skills 方法论

## 主干八环流程图

```mermaid
flowchart TD
    A["1 intake<br/>beads 任务先行"] --> B["2 grill<br/>逼问对齐"]
    B --> C["3 spec<br/>规格落盘"]
    C --> D["4 slice<br/>垂直切片 + HITL/AFK 标注"]
    D --> E{"5 实现分流"}
    E -->|"HITL 切片"| F["人在场协同<br/>worktree + TDD"]
    E -->|"AFK 切片"| G["Ralph 循环无人值守<br/>升级条件即停"]
    F --> H["6 dual-review<br/>Spec 轴 + Standards 轴"]
    G --> H
    H --> I["7 合并发布<br/>--no-ff 合回 develop<br/>deploy-prod 闭环"]
    I --> J["8 handoff<br/>会话交接 + bd close"]
```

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

## 环节 → skill / 工具承接对照表

| 主干环节 | 承接方 | 说明 |
|---|---|---|
| intake | `beads`（bd CLI） | 任务先行，无任务不动工 |
| grill | `grill-alignment` | 逼问协议，产出决策记录 |
| spec | superpowers `writing-plans` | 规格落盘，引用不重写 |
| slice | `slicing-tickets` | 垂直切片 + HITL/AFK 标注 + `bd create` |
| HITL 实现 | superpowers TDD 系（test-driven-development 等） | 人在场协同 |
| AFK 实现 | `afk-loop` | Ralph 循环 + 升级条件 + 红线 |
| dual-review | `dual-review` | Spec 轴 + Standards 轴，串联 gstack `review` |
| 合并发布（合并） | `worktree-discipline` | `--no-ff` 合回 develop，分支纪律 |
| 合并发布（发布） | gstack `deploy-prod` | 发布闭环 |
| handoff | `session-handoff` | 交接文件 + `bd close` |
| 全程纪律 | `context-budget`、`worktree-discipline` | 上下文预算 lean；分支/worktree 纪律全程生效 |
| 路由入口 | `pipeline` | 按状态指出下一步读谁，含降级规则 |
| 上游维护 | `upstream-sync` | 响应 check-upstream.sh 漂移报告 |
