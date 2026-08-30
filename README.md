# pipeline-skills
**English** | [简体中文](README.zh-CN.md)

A cross-project skills repository that codifies a HITL-at-edges delivery
pipeline: humans engage only at the two ends — alignment (grilling the
requirements until every decision point has an owner) and review (dual-axis
spec/standards scrutiny) — while the middle of the pipeline runs by slice
autonomy. Each vertical slice is classified as HITL (human-in-the-loop,
paired worktree + TDD) or AFK (unattended Ralph-style loop with strict
escalation conditions and red-line paths), because billing/data red lines
concentrate in a few modules: within one task, "change the billing formula"
is HITL while "add missing tests" can go AFK. Task tracking is beads-first
(`bd ready` / `bd create`), branches are managed in worktrees with
`--no-ff` merges, and every session ends with a handoff file.

This is a **thin methodology layer**: it only contains the AFK increment
and its own disciplines. Capabilities that already exist in
[superpowers](https://github.com/obra/superpowers) or gstack are referenced,
never rewritten. See [METHODOLOGY.md](METHODOLOGY.md) for the full
eight-ring pipeline (Chinese), degradation rules, and the ring-to-skill
mapping table.

> **Verified 2026-08-30** — full-chain walkthrough passed (Task 11):
`./install.sh` links all 9 skills, `./check-upstream.sh` exits 0 with no
UNREGISTERED, and a real end-to-end run (intake → grill → spec → slicing →
AFK/HITL execution → dual-review → `--no-ff` merge → handoff → takeover
verification) completed on a scratch repo. Record:
`.superpowers/sdd/2026-08-30-pipeline-skills/task-11-report.md`.

## Philosophy

**HITL at the edges, autonomy in the middle.** Humans engage only where
judgment is irreplaceable — grilling the requirements until every decision
point has an owner, and reviewing the diff against both spec and standards.
Everything between those two ends runs on slice autonomy.

Four commitments make that work:

- **Slice-level HITL/AFK classification.** Autonomy is decided per vertical
  slice, not per task. Billing/data red lines concentrate in a few modules,
  so inside one task "change the billing formula" stays HITL while "add
  missing tests" goes AFK. Every slice carries its label and the rationale.
- **No task, no work.** Beads is the intake of record (`bd ready` /
  `bd create`); even clarifying a requirement happens inside a task. The
  only degradation is a pure doc typo — and it still creates the bead first.
- **Discipline is global, not per-step.** Worktree rules (never commit
  directly to main/develop, `--no-ff` merges), context budget, and session
  handoffs apply to every slice, every session.
- **Reference, never rewrite.** This is a thin layer: superpowers writes
  specs and runs TDD, gstack reviews and deploys. `upstream.lock` +
  `check-upstream.sh` keep those references honest — drift is a signal,
  never silently absorbed.

```mermaid
flowchart TD
    A["1 intake — beads first"] --> B["2 grill — align by questioning"]
    B --> C["3 spec — written, with acceptance criteria"]
    C --> D["4 slice — vertical slices + HITL/AFK labels"]
    D --> E{"5 implement"}
    E -->|"HITL slice"| F["paired worktree + TDD"]
    E -->|"AFK slice"| G["Ralph loop, escalates on red lines"]
    F --> H["6 dual-review — Spec + Standards axes"]
    G --> H
    H --> I["7 merge & release — --no-ff into develop"]
    I --> J["8 handoff — session file + bd close"]
```

## Skills

| # | Skill | Purpose |
|---|-------|---------|
| 1 | `pipeline` | Router entry point: given the current state, says which skill to read next; owns the degradation rules |
| 2 | `grill-alignment` | Grilling protocol: question-by-question alignment, no answering for the user, termination conditions, decision record |
| 3 | `slicing-tickets` | Slices specs into vertical slices: independently verifiable, acceptance criteria, HITL/AFK labels with rationale, dependency order, `bd create` |
| 4 | `afk-loop` | Ralph-style unattended executor: implement → test → fix on failure → commit on green, with escalation conditions and red-line paths |
| 5 | `dual-review` | Dual-axis review: Spec axis (diff satisfies every acceptance criterion) + Standards axis, chained with gstack `review` |
| 6 | `worktree-discipline` | Branch discipline: never commit directly to main/develop, worktree naming, `--no-ff` merges, cleanup, beads state transitions |
| 7 | `session-handoff` | Handoff file: done / in-progress / decisions / next steps for the next session |
| 8 | `context-budget` | Context budget: keep the main session lean, delegate exploration to subagents, when to start a fresh session |
| 9 | `upstream-sync` | Upstream drift response: interpret drift reports, judge blast radius, mark skills for re-testing, update the lock |

## Install

**One-click, natural language (recommended).** Paste one line to your AI
agent — Claude Code, Codex, Cursor, or any agent that can fetch a URL and
run shell commands — and it does the rest:

> Install the pipeline-skills workflow: https://github.com/xavierxcn/pipeline-skills
> — read its INSTALL.md and follow it exactly.

中文版：

> 安装 pipeline-skills 工作流：https://github.com/xavierxcn/pipeline-skills ——读它的
> INSTALL.md 并严格照做。

The agent resolves the clone URL, installs missing prerequisites (`bd`,
superpowers, gstack `review`), clones to a permanent location, symlinks all
9 skills, and verifies the result with `check-upstream.sh`. The full
procedure is written for agents in [INSTALL.md](INSTALL.md).

**Manual.** Clone this repository to a permanent location (symlinks point
back into the checkout), then:

```bash
./install.sh
```

Idempotent: symlinks every `skills/<name>/` (that contains a `SKILL.md`)
into `~/.agents/skills/<name>`, and also into `~/.claude/skills/<name>`
when `~/.claude` exists. Symlinks, not copies — this repository stays the
single source of truth. Existing non-symlink entries are never overwritten.
Remove with `./uninstall.sh` (only symlinks pointing back into this
repository's `skills/` are removed).

## Usage

One-time per project, so beads can track the work:

```bash
bd init
```

Then just describe the work in natural language. The `pipeline` skill
routes by state — you never name the steps:

> **You:** Add a usage-based discount feature to the billing module.
> **Agent:** creates a bead (intake) → grills you until every decision has
> an owner (`grill-alignment`) → writes the spec (superpowers
> `writing-plans`) → cuts vertical slices with HITL/AFK labels
> (`slicing-tickets`) → implements each slice (paired TDD or `afk-loop`) →
> reviews the diff on both axes (`dual-review`) → merges `--no-ff`
> (`worktree-discipline`) → writes the handoff file and closes the bead
> (`session-handoff`).

Interrupt anytime — the next session reads the handoff file and resumes
where you left off. Small fixes degrade gracefully: a pure typo still gets
a bead (with "直接改" noted in its description) but skips
grill/spec/slicing — never implementation, review, or merge.

You can also invoke any skill directly by name ("use `dual-review` on this
diff"), and maintain the install itself:

| Task | Command |
|------|---------|
| Update | `cd ~/code/pipeline-skills && git pull && ./install.sh` |
| Health check | `./check-upstream.sh` |
| Uninstall | `./uninstall.sh` |

## Upstream drift

`upstream.lock` registers every upstream reference
(`consumer|type|name|path-or-command|hash|date`); `./check-upstream.sh`
verifies existence and hashes and warns about unregistered references.
Exit code is non-zero when any entry is MISSING or CHANGED. Drift is
handled by the `upstream-sync` skill — never blindly refresh a hash.

## Relationship to superpowers / gstack

- **Reference, don't rewrite.** Spec writing leans on superpowers
  `writing-plans`; HITL implementation leans on the superpowers TDD series;
  release goes through gstack `deploy-prod`; dual-review chains the gstack
  `review` structural scan.
- **Complementary, not competing.** This repository adds what neither
  provides: the grilling protocol, slice-level HITL/AFK classification,
  the unattended loop with escalation, handoff and context-budget
  disciplines, and the upstream drift registry that keeps the thin-layer
  references honest.
