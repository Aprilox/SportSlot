#!/usr/bin/env bash
# Lance le build de prod (après `pnpm build`) et vérifie que les pages et API clés répondent 200.
# Garde-fou CI : aucun merge/push automatique si ce script échoue.
set -euo pipefail

PORT="${PORT:-3100}"
LOG="$(mktemp)"
PORT="$PORT" ./node_modules/.bin/next start > "$LOG" 2>&1 &
SERVER=$!
trap 'kill "$SERVER" 2>/dev/null || true' EXIT

for _ in $(seq 1 60); do
  curl -sf "http://localhost:$PORT/api/health" > /dev/null && break
  kill -0 "$SERVER" 2>/dev/null || break # le serveur a planté : inutile d'attendre
  sleep 1
done

for path in / /admin /admin/login /api/health /api/config /api/data; do
  code="$(curl -s -o /dev/null -w '%{http_code}' "http://localhost:$PORT$path" || true)"
  echo "$path -> $code"
  if [ "$code" != 200 ]; then
    cat "$LOG"
    exit 1
  fi
done
