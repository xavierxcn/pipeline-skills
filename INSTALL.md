# INSTALL.md — agent-driven install for pipeline-skills

> 这份文件是写给 AI agent 的安装程序。人类用户只需把一句话发给 agent（见
> README 的 Install 一节），剩下的由 agent 按本文件逐步执行。
>
> This file is the install procedure, written for an AI agent. The human only
> pastes one line (see README → Install); the agent executes every step below.

Execute top to bottom. Do not skip the verification step.

## 0. Resolve the clone URL

- If the user's request contains a GitHub URL for this repository, use it.
- If you are reading this file at
  `https://raw.githubusercontent.com/<owner>/<repo>/<ref>/INSTALL.md`,
  the clone URL is `https://github.com/<owner>/<repo>.git`.
- Default destination: `~/code/pipeline-skills`. It MUST be a permanent
  location — `install.sh` creates symlinks that point back into this
  checkout, so moving or deleting the checkout later breaks the install.
  If the user prefers another path, use it consistently everywhere below.

## 1. Prerequisites — check first, install only what is missing

1. **git** — `command -v git`. If missing, install git via the OS package
   manager before continuing.
2. **bd (beads task tracker)** — `command -v bd`. If missing:
   - macOS: `brew install beads`
   - other platforms: follow https://github.com/steveyegge/beads
   Verify afterwards: `bd --version`.
3. **superpowers skills** — test
   `[ -f ~/.agents/skills/superpowers/writing-plans/SKILL.md ]`. If missing:
   ```bash
   git clone --depth 1 https://github.com/obra/superpowers.git ~/code/superpowers
   mkdir -p ~/.agents/skills
   ln -sfn ~/code/superpowers/skills ~/.agents/skills/superpowers
   ```
   If the user already installed superpowers some other way, do not reinstall
   — just make `~/.agents/skills/superpowers` point at its `skills/` directory.
4. **gstack `review` skill** — test
   `[ -f ~/.claude/skills/review/SKILL.md ]`. If missing, preferred path is
   gstack's own installer (requires Bun, installs all of gstack):
   ```bash
   git clone --single-branch --depth 1 https://github.com/garrytan/gstack.git ~/.claude/skills/gstack
   cd ~/.claude/skills/gstack && ./setup
   ```
   Minimal fallback (satisfies only the `dual-review` chain, without the rest
   of gstack): symlink the `review` skill directory from any gstack checkout —
   it lives at the repository root, next to its own `SKILL.md`:
   ```bash
   mkdir -p ~/.claude/skills
   ln -sfn <gstack-checkout>/review ~/.claude/skills/review
   ```

## 2. Clone pipeline-skills

```bash
git clone <REPO_URL> ~/code/pipeline-skills
cd ~/code/pipeline-skills
```

If the user already cloned it, `cd` into that checkout and skip this step.

## 3. Install the skills

```bash
./install.sh
```

Idempotent: symlinks every `skills/<name>/` into `~/.agents/skills/`, and
also into `~/.claude/skills/` when `~/.claude` exists. It never overwrites
real directories or foreign symlinks — those print `SKIP`. If any `SKIP`
line appears, report the conflicting path to the user and continue with the
rest; do not force-overwrite.

## 4. Verify

```bash
./check-upstream.sh
```

Interpret the output exactly:

- All lines `OK` and exit code 0 → install is complete and healthy.
- Any `MISSING` line → that prerequisite from step 1 is not actually
  installed; fix it and re-run this step.
- Any `CHANGED` line → an upstream dependency was modified since it was
  registered. Do NOT silently accept this; it is handled by the
  `upstream-sync` skill. Report it to the user.
- `UNREGISTERED` lines are warnings only; they do not affect the exit code.

## 5. Report to the user

On success, report:

- the 9 skills now linked (list them from `./install.sh` output);
- that the `pipeline` skill will route any new development task
  automatically (intake → grill → spec → slice → HITL/AFK → dual-review →
  merge → handoff);
- that each project needs beads initialized once (`bd init` in the project
  root) before the intake step has tasks to pull.

## Update / uninstall

- Update: `cd ~/code/pipeline-skills && git pull && ./install.sh`, then
  re-run `./check-upstream.sh`.
- Uninstall: `./uninstall.sh` — removes only symlinks that point back into
  this repository's `skills/`; everything else is left untouched.
