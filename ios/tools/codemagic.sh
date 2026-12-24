#!/bin/bash
# 用法：cm.sh start | wait <build_id>。token 從使用者環境變數讀，不印出來
T=$(powershell -NoProfile -Command "[Environment]::GetEnvironmentVariable('CM_API_TOKEN','User')" | tr -d '\r\n ')
A=https://codemagic.io/api/v3
if [ "$1" = start ]; then curl -s -X POST -H "x-auth-token: $T" -H 'Content-Type: application/json' -d '{"workflow_id":"compile","branch":"work/ui-rework-1224"}' $A/apps/6b2cd6a471d98ce5593cc83c/builds; exit; fi
prev=""
while true; do
  s=$(curl -s -H "x-auth-token: $T" $A/builds/$2 | python -c "import json,sys;d=json.load(sys.stdin);d=d.get('data',d);print(d.get('status'))" 2>/dev/null)
  [ "$s" != "$prev" ] && echo "Codemagic $s"; prev="$s"
  case "$s" in finished|failed|canceled|timeout|skipped|warning) break;; esac
  sleep 30
done
