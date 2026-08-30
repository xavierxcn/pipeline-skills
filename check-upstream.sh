#!/usr/bin/env bash
# 上游漂移检测：核验 upstream.lock 每条引用的存在性与 hash
# 退出码非零 = 存在 MISSING/CHANGED；UNREGISTERED 仅告警
set -uo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOCK="$REPO_DIR/upstream.lock"
drift=0
# shasum 优先（macOS/BSD），缺失时回退 sha256sum（GNU）；两者输出均为
# "hash  filename" 形态，cut 取第一列对两种格式通用
if command -v shasum >/dev/null 2>&1; then
  hash_cmd=(shasum -a 256)
else
  hash_cmd=(sha256sum)
fi

while IFS='|' read -r consumer type name target hash date || [ -n "$consumer" ]; do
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
  current="sha256:$("${hash_cmd[@]}" "$path" | cut -d' ' -f1)"
  if [ "$current" != "$hash" ]; then
    echo "CHANGED   $consumer -> $name"; drift=1
  else
    echo "OK        $consumer -> $name"
  fi
done < "$LOCK"

# 未登记引用告警：SKILL.md 中出现但 lock 未覆盖的上游引用
if [ -d "$REPO_DIR/skills" ]; then
  grep -rhoE --include=SKILL.md 'REQUIRED SUB-SKILL:\*\* *Use [a-z0-9:-]+' "$REPO_DIR/skills" 2>/dev/null \
    | sed 's/.*Use //' | sort -u | while read -r ref; do
    grep -q "|$ref|" "$LOCK" || echo "UNREGISTERED  $ref"
  done
fi

exit "$drift"
