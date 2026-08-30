---
name: upstream-sync
description: Use when check-upstream reports MISSING or CHANGED drift, when upstream skill libraries (superpowers, gstack, mattpocock-skills) or the bd CLI were updated, or when references to external skills may be stale.
---

# upstream-sync（上游变更响应）

进入条件：`./check-upstream.sh` 报 MISSING/CHANGED（exit 非零），或已知上游
skill 库 / bd CLI 升级。lock 里的 hash 是"已核对影响面"的凭证，不是同步开关。

## 处理顺序：MISSING 先于 CHANGED

先清 MISSING（引用已断，链路缺环节），再逐条处理 CHANGED；同轮报告两者
都有时，CHANGED 排在全部 MISSING 之后。

## MISSING：修引用或摘环节

上游文件不存在 / 命令消失。二选一，不允许第三态（留着断链"以后再说"）：

- **修引用**：上游搬家或改名 → 更新 lock 的名称与路径；hash 按下方
  CHANGED 纪律重登记（先读上游现状）。
- **摘环节**：上游能力确实消失 → 从 METHODOLOGY.md 环节对照表摘除该环节，
  **同步 `pipeline` 路由**（状态指向与降级规则），受影响 skill 正文一并清理。

## CHANGED：四步，缺一不可

**禁止不看变更直接刷新 hash。**

1. **读上游变更**：上游是 git 仓 → `git log` / `git diff` 看登记日之后的
   变更；有 changelog 读 changelog；都没有 → 通读新版 SKILL.md 全文，对照
   本仓引用它时的语义预期。说不出"上游改了什么" = 此步未完成。
2. **判影响**：逐条对照引用方语义（哪个 skill、哪一环、依赖它什么行为），
   输出判定：**受影响 / 不受影响**，附证据（变更内容 + 引用位置）。
3. **受影响 → 建 bd 任务**：`bd create` 给受影响 skill 建任务，标注
   **"需重跑 RED-GREEN-REFACTOR"**——上游语义变了，该 skill 的 testing.md
   证据链过期，重测不是顺手改正文能替代的。
4. **结论落定后才更新 lock**：重算 `shasum -a 256`，更新该行 hash 与
   登记日期。不受影响也更新（消除漂移），但判定与依据要落在任务或提交
   说明里，不许无痕刷新。

CHANGED 不允许"暂缓升级、留着当待办信号"式悬挂：影响判定与建任务是
收敛动作，做完 lock 必须回到全绿。悬挂的 CHANGED 并不阻塞检测本身——
脚本每轮照常运行——但仓库持续非绿（每轮 exit 非零），漂移信号退化为
常驻噪音，掩盖新的 MISSING。

## `# watch:` 源：人工评估，不自动跟

lock 中 `# watch:` 注释登记的灵感源（如 mattpocock/skills）：由人评估
是否吸收，**不自动跟**——不做 hash 登记，不纳入本轮漂移处理；agent 只在
人工要求时摘要其变更供评估。

## 借口表

| 借口 | 反制 |
|---|---|
| "CHANGED 就是上游更新了，重算 hash 填进去即可" | hash 是"已核对影响面"的凭证不是同步开关：不读变更就刷新，漂移检测退化成自动跟随 |
| "影响我评估过了，引用方正文顺手改两句就适配" | 顺手改正文替代不了重测：受影响 = testing.md 证据链过期，建 bd 任务标"需重跑 RED-GREEN-REFACTOR" |
| "拿不准就先不动 lock，CHANGED 留着当待办信号" | 悬挂的 CHANGED 让 check-upstream.sh 持续 exit 非零：判定 + 建任务 + 更新 lock 是一轮内的收敛动作 |
| "判定结论我知道就行，不用落库" | 无载体的判定不可追溯：受影响走 bd 任务，不受影响也要把判定与依据写进任务或提交说明 |
| "报告里 MISSING 和 CHANGED 混着，按行序逐条处理" | 顺序反了：MISSING 先于 CHANGED——断链优先于内容漂移，CHANGED 排在全部 MISSING 之后 |
| "`# watch:` 源也登记 hash 一起跟" | watch 源是灵感源不是依赖：人工评估是否吸收，不自动跟、不做 hash 登记 |

## 红旗（出现即停）

- lock 的 hash/日期改了，却说不出上游改了什么——顺序反了，回到第 1 步。
- 没有受影响/不受影响判定（或判定无证据）就更新 lock。
- 受影响却只想改引用方正文，不建"需重跑 RED-GREEN-REFACTOR"的 bd 任务。
- CHANGED 被留成待办信号、lock 悬挂不收敛。
- MISSING 断链被跳过，先去处理 CHANGED。
- `# watch:` 源被当作普通 CHANGED 自动跟随或登记。
