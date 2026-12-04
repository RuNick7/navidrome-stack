#!/usr/bin/env bash
# Сторож slskd: если он две проверки подряд (по cron раз в 10 минут) не в сети Soulseek — перезапустить.
# slskd бывает зависает в «Disconnecting» и сам не переподключается: 27.11–04.12.2026 так простояла
# неделя, а его healthcheck смотрит только веб-интерфейс и показывал «healthy».
#   */10 * * * * cd /root/navidrome-stack && scripts/slskd-watchdog.sh >> data/slskd-watchdog.log 2>&1
set -uo pipefail
cd "$(dirname "$0")/.."
key="$(grep -E '^SLSKD_API_KEY=' .env | cut -d= -f2-)"
mark=data/slskd-watchdog.offline
state="$(curl -s -m 15 -H "X-API-Key: $key" http://127.0.0.1:5030/api/v0/application |
  python3 -c 'import json, sys; s = json.load(sys.stdin).get("server", {}); print("online" if s.get("isLoggedIn") else s.get("state") or "?")' 2>/dev/null)"
state="${state:-no answer}"
if [ "$state" = "online" ]; then
  rm -f "$mark"
  exit 0
fi
if [ -f "$mark" ]; then
  echo "$(date '+%F %T') slskd не в сети Soulseek вторую проверку подряд ($state, раньше: $(cat "$mark")) — перезапускаю"
  docker compose restart slskd >/dev/null 2>&1 || echo "$(date '+%F %T') перезапуск не удался"
  rm -f "$mark"
else
  echo "$state" > "$mark"
fi
