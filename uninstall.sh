#!/usr/bin/env bash
# 卸载：遍历两个目标目录，仅删除"符号链接且指向本仓库 skills/"的条目，其余不动
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILLS_SRC="$REPO_DIR/skills"

targets=("$HOME/.agents/skills")
[ -d "$HOME/.claude" ] && targets+=("$HOME/.claude/skills")

for target in "${targets[@]}"; do
  [ -d "$target" ] || continue
  for link in "$target"/*; do
    [ -L "$link" ] || continue
    dest="$(readlink "$link")"
    case "$dest" in
      "$SKILLS_SRC"/*) rm "$link" && echo "RM   $link" ;;
    esac
  done
done
