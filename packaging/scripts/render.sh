#!/usr/bin/env bash
# Fills a packaging template: render.sh TEMPLATE OUT KEY=VALUE...
# Every {{KEY}} in TEMPLATE is replaced by VALUE; a {{KEY}} left over is an error.
set -euo pipefail
tmpl=$1 out=$2
shift 2
content=$(cat "$tmpl")
for kv in "$@"; do
  key=${kv%%=*}
  value=${kv#*=}
  content=${content//"{{$key}}"/$value}
done
if left=$(grep -o '{{[A-Z0-9_]*}}' <<< "$content"); then
  echo "::error::$tmpl: no value for $(sort -u <<< "$left" | tr '\n' ' ')" >&2
  exit 1
fi
mkdir -p "$(dirname "$out")"
printf '%s\n' "$content" > "$out"
