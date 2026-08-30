# v1.1 候选清单（最终全分支审查的"留"项，2026-08-30）

来源：最终审查（PASS）判定不阻塞、留后续的 deferred minor。逐条处置：

## skill 正文候选（改动须回该 skill 的 RED-GREEN-REFACTOR）

- **grill-alignment**：协议无沉默出口（用户连续 N 轮无回应无终止路径）。候选修法"停止追问、转
  session-handoff 阻塞项待用户拍板"。已记 skills/grill-alignment/testing.md 已知缺口。
- **worktree-discipline**：多切片依赖时按依赖序 bd close 的口径补充（bd 守护已拦截乱序，正文未写）。
- **upstream-sync**：cli 类引用（bd 升级）的"读上游变更"路径补一句（"对比 --version 与
  release notes"）；第 37 步"重算 shasum -a 256"措辞与脚本 fallback 能力对齐。
- **slicing-tickets**：ML 依赖片（LLM 提取/语义检索）的 HITL 判定口径收紧候选（当前偏宽，方向安全）。
- **context-budget**：">3 个文件"改为">3 个不同文件"（两字收紧）；description 补"日志分析"触发词
  （需 plan 层决策，frontmatter 与 brief 逐字锁定的约束）。
- **spec 撰写惯例**：切片验收的 diff 基线写"开工时 develop 基点"而非固定哈希（T11 实战教训）。

## 环境/上游（本仓无能为力，等待上游）

- gstack `review` skill 缺其正文引用的 checklist.md（上游环境问题）。
- bd CLI 升级时按 upstream-sync 四步纪律处理，cli 行为验证路径见上一条 upstream-sync 候选。

## 过程记录类（不改，保留原样以免失真）

- 各 testing.md 的记录瑕疵（引号字形、逐字标签措辞、借口表并集表述等）——诚实性标注已在。
