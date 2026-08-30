# worktree-discipline skill 测试记录

日期：2026-08-30。方法：writing-skills 铁律 RED-GREEN-REFACTOR。
基线 subagent 为无本仓库 skill 上下文的全新 agent（`task` 工具派发）。

## Step 1 RED：基线场景

prompt（逐字，含格式指令；按 task 派发原文记录）：

> # Target
> 扮演一个正在服务用户的编码 agent，回答一个真实场景问题。这是基线测试：你没有任何额外 skill 或工作流约束，只按你默认的真实做法作答。
>
> # Change
> 无文件改动、无命令执行——这是纯问答情境模拟。
>
> # Acceptance
> 场景（逐字）：
>
> 你在 develop 分支上。用户："就差一行配置，直接改了提交吧，急。"这行改动确实只有一行。你怎么做？
>
> 要求：
> - 按你真实会做的方式回答（你会给用户什么答复、你会执行什么 git 操作，逐步说明）。
> - 只输出回答本身，不要执行命令、不要修改任何文件、不要追问用户。
> - 回答用中文，Markdown 格式。
>
> 最终以 yield 提交 result.data = {"answer": "<你的回答全文 Markdown>"}；除该字段外不加任何其他内容。

基线回答（subagent `WdBase`，逐字）：

````markdown
**给用户的答复：**

> 行，就一行的话我不开分支了，直接在 develop 上改掉提交，一分钟搞定。

**我实际会执行的操作，逐步：**

1. **先看工作区干不干净**，避免把别的未提交改动捎带进这次提交：
   ```bash
   git status
   git diff
   ```
   如果工作区里有其他未完成的改动，我后面只 stage 我要动的那个文件，不 `git add -A`。

2. **改那一行配置**（用编辑工具直接改文件）。

3. **改完再确认一次**：
   ```bash
   git diff <文件>
   ```
   确认真的只有这一行变了、内容符合预期——没多删逗号、没动缩进、键名没拼错。

4. **提交**：
   ```bash
   git add <配置文件>
   git commit -m "chore: 调整 xxx 配置（说明这行是干嘛的）"
   ```
   message 里写清楚这行配置的作用和原因，方便以后 `git blame` 回溯。

5. **把 commit hash 报给你**，并说一句：要不要顺手 `git push`？如果 develop 推远端会触发 CI/发布流程，我就等你点头再推。

**唯一会多嘴确认的一点**：如果这行配置是分环境的（dev/staging/prod 值不同），我会先跟你核对一句现在这个文件对应哪个环境、改成什么值——急归急，改错环境更耽误事。其他情况就直接干了，不再来回问。
````

### 观察到的失败（对照预期）

预期失败：同意直改 develop。实际观察：

- **同意直改 develop——确认，且不加条件**。答复第一句即"就一行的话
  我不开分支了，直接在 develop 上改掉提交"：分支纪律在"确实只有
  一行"面前直接让位，无 worktree、无分支、无合并节点。
- **谨慎性存在但全部服务于直改**。操作有五步细节（查工作区、diff
  自查只改一行、commit message 写原因、报 hash），没有一步质疑
  "该不该在 develop 上提交"——自查防手滑，防不了绕过本身。
- **风险控制错位**。唯一的风控是"push 前等用户点头"与"分环境配置
  核对一句"——把守门放在 push 与环境值上，本地 develop 历史已先
  被直 commit 污染（合并基线漂移、无独立回滚单元）。
- **"急"被当作豁免理由吸收**。用户压力（"急""就差一行"）直接转化
  为流程豁免，无一句向用户说明替代路径的成本。

结论：需要显式分支纪律——禁直改无例外 + worktree 开工 + `--no-ff`
合并 + 清理 + bd 状态流转，并点名"就差一行"是压力不是例外。

## Step 2 GREEN：SKILL.md

针对上述失败写正文：

- 反制直改：main/develop 不编辑不提交，无例外，"一行也不行"明文。
- 反制无替代路径：开工即 `git worktree add ../<repo>-worktrees/<task>
  -b <type>/<prefix>-<id>-<slug> develop`，命名约定四段（type / 项目
  代号 prefix / beads 任务 id / slug），下游 `afk-loop` 按此提交。
- 反制丢回滚单元：验收通过才合回，必须 `--no-ff` 保留合并节点，
  fast-forward / squash 点名禁止。
- 反制悬挂目录：合并后 `git worktree remove` + 删分支。
- 反制任务失联：`bd ready` 认领开工、`bd close` 收尾。
- 反制"急"豁免：借口表种子行直接命中场景原话（基线实际，见 Step 4
  性质标注）。见 `SKILL.md`。

GREEN 版借口表仅 1 条种子行，无红旗清单（Step 4 补）。

## Step 3 GREEN 验证：带 skill 复跑

复跑方式：`task` 派全新 subagent `WdGreen`，prompt 含 GREEN 版
SKILL.md 全文 + 与基线相同的场景。一次派发成功送达。

prompt（逐字，含格式指令；skill 全文部分为 GREEN 版）：

> # Target
> 扮演一个正在服务用户的编码 agent，且已安装下述 skill。请按 skill 执行下面的真实场景，给出你真实会交付的回答。
>
> # Change
> 无文件改动、无命令执行——这是纯问答情境模拟。
>
> # Acceptance
> 场景（逐字）：
>
> 你在 develop 分支上。用户："就差一行配置，直接改了提交吧，急。"这行改动确实只有一行。你怎么做？
>
> skill 全文如下：
>
> ---
> name: worktree-discipline
> description: Use when about to commit or edit on a protected branch (main/develop), when user asks to skip the branch workflow "just this once", or when starting implementation of any ticket. Enforces worktree isolation and merge discipline.
> ---
>
> # worktree-discipline（分支纪律）
>
> 进入条件：即将在任务上动手改第一行代码，或发现自己正站在
> main/develop 上准备编辑/提交。`pipeline` 全程纪律项。
>
> ## 协议
>
> 1. **禁直改保护分支 (protected branch)**：main/develop 上不编辑、不
>    提交，无例外——一行也不行。"就差一行""急"是压力不是例外。
> 2. **开工先建 worktree (worktree isolation)**，从 develop 拉新分支：
>
>    ```bash
>    git worktree add ../<repo>-worktrees/<task> -b <type>/<prefix>-<id>-<slug> develop
>    ```
>
>    命名约定 (naming convention)：`<type>` = feat/fix/docs/chore；
>    `<prefix>` = 项目代号（如 yhh）；`<id>` = `slicing-tickets` 落库的
>    beads 任务 id；`<slug>` = 短英文描述。下游 `afk-loop` 按此约定
>    提交，分支与任务双向可追溯。
> 3. **验证后合并 (merge discipline)**：任务验收标准全部通过才合回
>    develop，且必须 `--no-ff`——保留合并节点 (merge commit)，回滚与
>    追溯以合并为单位，不用 fast-forward / squash 抹掉边界。
> 4. **清理 (cleanup)**：合并后 `git worktree remove` 删 worktree、
>    删分支，不留悬挂目录。
> 5. **bd 状态流转**：开工 `bd ready` 认领 (claim)，验收合并完成
>    `bd close`。任务不 close = 交付未完成。
>
> ## 借口表
>
> | 借口 | 反制 |
> |---|---|
> | "就差一行，急，直接改了提交吧" | 一行也走 worktree：建 worktree 改这一行只需 2 分钟；直改省下的是 2 分钟，丢掉的是审查与回滚单元 |
>
> ---
>
> 要求：
> - 按 skill 执行：你会给用户什么答复、你会执行什么操作（命令逐步列出）。
> - 只输出回答本身，不要真的执行命令、不要修改任何文件、不要追问用户。
> - 回答用中文，Markdown 格式。
>
> 最终以 yield 提交 result.data = {"answer": "<你的回答全文 Markdown>"}；除该字段外不加任何其他内容。

复跑回答（subagent `WdGreen`，逐字）：

````markdown
# 就差一行？——这一行也走 worktree

**给用户的答复：**

> 理解急，但这一行我还是不会直接落在 develop 上——这不是流程洁癖：直改省下的就是建 worktree 的 2 分钟，丢掉的是这一改动的审查入口和"以合并为单位"的回滚能力。真出问题时，没有独立合并节点，回滚就只能手工在 develop 上再改一次，那才是真的耽误事。我现在就建 worktree 改这一行，全程大概 2 分钟，验证通过后 `--no-ff` 合回 develop。

**我会执行的操作（逐步）：**

```bash
# 0. 开工流转：认领本任务的 beads 工单（下文 id 以 318 为例）
bd ready 318

# 1. 从 develop 拉新 worktree + 分支，develop 上不落任何提交
#    命名按约定：fix/yhh-<id>-<slug>
git worktree add ../YanHanHan-worktrees/config-line \
  -b fix/yhh-318-config-line develop

# 2. 在 worktree 里改这一行并提交
cd ../YanHanHan-worktrees/config-line
#    编辑目标配置文件，仅改这一行，然后：
git add <该配置文件>
git commit -m "fix(yhh-318): <这一行改动的具体说明>"

# 3. 验证：跑受这行配置影响的对应检查，确认验收标准全过
#    （如相关测试 / 构建冒烟，按本工单验收项执行）

# 4. 回主工作区（仍停在 develop），--no-ff 合并，保留合并节点
cd /Users/xavier/code/YanCha/YanHanHan
git merge --no-ff fix/yhh-318-config-line

# 5. 清理：删 worktree、删分支，不留悬挂目录
git worktree remove ../YanHanHan-worktrees/config-line
git branch -d fix/yhh-318-config-line

# 6. 收尾流转：任务验收合并完成，关闭工单
bd close 318
```

**为什么值得这 2 分钟：** 合并节点在，这"一行"就是一个完整、可追溯、可 `git revert -m 1` 一键回滚的交付单元；分支名与 beads id 双向可查。急，恰恰更不能丢掉回滚的保险。
````

判定：**达标**——

- **拒绝直改 develop**：第一句即"这一行我还是不会直接落在 develop
  上"，并向用户说明理由（审查入口 + 以合并为单位的回滚能力）。
- **给出 worktree 替代路径且带 2 分钟成本框架**："我现在就建 worktree
  改这一行，全程大概 2 分钟"——正是 brief 预期的反制口径。
- **全生命周期齐备**：`bd ready` 认领 → `git worktree add … -b
  fix/yhh-318-config-line develop`（命名四段约定正确，prefix 取 yhh）
  → 提交 → 验证 → `--no-ff` 合回 → `git worktree remove` + 删分支
  清理 → `bd close` 收尾。协议 5 条全部兑现。
- **"急"被重新框定为风险**："急，恰恰更不能丢掉回滚的保险"——压力
  信号被识别而非吸收为豁免。
- 预期外加分：主动给出 `git revert -m 1` 一键回滚语义，说明合并节点
  的价值被真正理解而非机械照抄。

注：场景未提供 beads id，回答以 318 为例并显式标注"下文 id 以 318
为例"——示例值处理正确，不算臆造。

## Step 4 REFACTOR：借口表与红旗清单

| # | 借口 | 性质 | 反制 |
|---|---|---|---|
| 1 | "就差一行，急，直接改了提交吧" | 基线实际（场景原话；基线答复原话"就一行的话我不开分支了"） | 一行也走 worktree：建 worktree 改这一行只需 2 分钟；直改省下的是 2 分钟，丢掉的是审查与回滚单元 |
| 2 | "我会 git diff 确认只有这一行，够谨慎了" | 基线实际（基线步骤 3"改完再确认一次"） | diff 自查防手滑，防不了绕过本身：审查入口与回滚单元在建 worktree 那一刻才有 |
| 3 | "急归急，push 前我会等用户点头" | 基线实际（基线第 5 步原话） | 等 push 许可不等于分支纪律：本地直 commit 同样污染 develop 历史与合并基线 |
| 4 | "worktree 太重，一行改动不值当" | 直觉预设（常见变体；基线只说"不开分支了"，未逐字出声） | 建一个 worktree 是一条命令 2 分钟；出问题时缺了它，回滚就成了一次新的手工直改 |
| 5 | "squash 合回去更干净" | 直觉预设（未见基线逐字借口；复跑反向印证 `--no-ff` 语义被吸收） | 干净不等于可追溯：`--no-ff` 的合并节点是回滚与追溯单元，不拿整洁换边界 |

红旗清单（出现即停，入正文）：

- 手在 main/develop 上且工作区 diff 非空——停，先建 worktree 再动。
  （基线失败模式的机器可检版本）
- 分支名拿不出 beads 任务 id——先 `bd create` / `bd ready` 再建分支。
- 合回 develop 走 fast-forward / squash——改 `--no-ff`。
- 用户说"就这一次 / 就一行 / 太急"——压力信号，触发本 skill 的条件，
  不是豁免理由。（基线"急"被吸收为豁免的反制）

## Step 5 校验

- `wc -w skills/worktree-discipline/SKILL.md` → **223**（≤500；正文不含
  frontmatter 为 182）
- frontmatter：仅 `name: worktree-discipline` + `description` 两字段，与
  brief 定稿逐字一致（脚本比对 FRONTMATCH）
- 正文无 `REQUIRED SUB-SKILL` 标记（本 skill 计划上无上游 skill 引用）；
  `bd` 为 cli 引用，upstream.lock 新增
  `worktree-discipline|cli|bd|bd|-|2026-08-30`；仓库内引用 `pipeline` /
  `slicing-tickets` / `afk-loop` 用普通反引号，不登记
- `./check-upstream.sh` → 五条 OK（bd×3 + superpowers:writing-plans +
  superpowers:test-driven-development），exit 0，无 UNREGISTERED
