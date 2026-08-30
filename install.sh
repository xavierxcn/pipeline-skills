#!/usr/bin/env bash
# 幂等安装：把本仓库 skills/ 下每个 skill 符号链接到各 runtime 发现路径
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILLS_SRC="$REPO_DIR/skills"

targets=("$HOME/.agents/skills")
[ -d "$HOME/.claude" ] && targets+=("$HOME/.claude/skills")

for target in "${targets[@]}"; do
  mkdir -p "$target"
  for skill_dir in "$SKILLS_SRC"/*/; do
    [ -f "$skill_dir/SKILL.md" ] || continue
    name="$(basename "$skill_dir")"
    link="$target/$name"
    if [ -e "$link" ] && [ ! -L "$link" ]; then
      echo "SKIP $link: 已存在实体目录/文件，不覆盖" >&2
      continue
    fi
    if [ -L "$link" ]; then
      existing="$(readlink "$link")"
      case "$existing" in
        "$SKILLS_SRC"/*) ;;
        *)
          echo "SKIP $link: 符号链接指向本仓之外（${existing}），不覆盖" >&2
          continue
          ;;
      esac
    fi
    ln -sfn "$skill_dir" "$link"
    echo "OK   $link -> $skill_dir"
  done
done
