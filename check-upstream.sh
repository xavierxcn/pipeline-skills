#!/usr/bin/env bash
# 上游漂移检测：核验 upstream.lock 每条引用的存在性与 hash
# 退出码非零 = 存在 MISSING/CHANGED；UNREGISTERED 仅告警
set -uo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOCK="$REPO_DIR/upstream.lock"
drift=0

while IFS='|' read -r consumer type name target hash date; do
  case "$consumer" in ''|'#'*) continue;; esac
  if [ "$type" = cli ]; then
    if command -v "$name" >/dev/null 2>&1; then
      echo "OK        $consumer -> cli:$name"
    else
      echo "MISSING   $consumer -> cli:$name"; drift=1
    fi
    continue
  fi
  path="${target/#\~/$HOME}"
  if [ ! -f "$path" ]; then
    echo "MISSING   $consumer -> $name ($path)"; drift=1; continue
  fi
  current="sha256:$(shasum -a 256 "$path" | cut -d' ' -f1)"
  if [ "$current" != "$hash" ]; then
    echo "CHANGED   $consumer -> $name"; drift=1
  else
    echo "OK        $consumer -> $name"
  fi
done < "$LOCK"

# 未登记引用告警：SKILL.md 中出现但 lock 未覆盖的上游引用
if [ -d "$REPO_DIR/skills" ]; then
  grep -rhoE 'REQUIRED SUB-SKILL:\*\* *Use [a-z0-9:-]+' "$REPO_DIR/skills" 2>/dev/null \
    | sed 's/.*Use //' | sort -u | while read -r ref; do
    grep -q "|$ref|" "$LOCK" || echo "UNREGISTERED  $ref"
  done
fi

exit "$drift"
