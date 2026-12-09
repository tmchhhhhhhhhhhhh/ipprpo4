#!/usr/bin/env bash
# Проверка готовности и smoke test REST API приложения в Docker-контейнере.
# Параметры (переменные окружения):
#   BASE_URL      - адрес приложения (по умолчанию http://localhost:8080)
#   CONTAINER     - имя контейнера, который нужно контролировать
#   WAIT_SECONDS  - сколько секунд ждать готовности (по умолчанию 60)
#   INTERVAL      - пауза между опросами в секундах (по умолчанию 2)
set -u

BASE_URL="${BASE_URL:-http://localhost:8080}"
CONTAINER="${CONTAINER:-}"
WAIT_SECONDS="${WAIT_SECONDS:-60}"
INTERVAL="${INTERVAL:-2}"
BODY_FILE="$(mktemp)"
trap 'rm -f "$BODY_FILE"' EXIT

fail() {
  echo "::error::$1"
  exit 1
}

# http_code METHOD URL [JSON] -> печатает HTTP-код, тело ответа сохраняется в BODY_FILE
http_code() {
  local method="$1" url="$2" data="${3:-}"
  if [ -n "$data" ]; then
    curl -s -o "$BODY_FILE" -w '%{http_code}' --max-time 5 \
      -X "$method" -H 'Content-Type: application/json' -d "$data" "$url"
  else
    curl -s -o "$BODY_FILE" -w '%{http_code}' --max-time 5 -X "$method" "$url"
  fi
}

check() {
  # check "описание" ожидаемый_код фактический_код
  if [ "$2" = "$3" ]; then
    echo "[OK]   $1: HTTP $3"
  else
    echo "[FAIL] $1: ожидался HTTP $2, получен HTTP $3"
    echo "Тело ответа: $(cat "$BODY_FILE")"
    fail "Smoke test не пройден на проверке: $1"
  fi
}

# ---------- 1. Ожидание готовности ----------
echo "== Ожидание готовности приложения: $BASE_URL (до ${WAIT_SECONDS} с) =="
elapsed=0
ready=0
while [ "$elapsed" -lt "$WAIT_SECONDS" ]; do
  if [ -n "$CONTAINER" ] && [ "$(docker inspect -f '{{.State.Running}}' "$CONTAINER" 2>/dev/null)" != "true" ]; then
    fail "Контейнер $CONTAINER остановился до готовности приложения"
  fi
  code="$(http_code GET "$BASE_URL/api/tasks" 2>/dev/null || true)"
  if [ "$code" = "200" ]; then
    ready=1
    break
  fi
  echo "  [${elapsed} с] приложение ещё не готово (HTTP ${code:-нет ответа})"
  sleep "$INTERVAL"
  elapsed=$((elapsed + INTERVAL))
done
[ "$ready" -eq 1 ] || fail "Приложение не стало готовым за ${WAIT_SECONDS} с"
echo "Приложение готово через ~${elapsed} с"

# ---------- 2. Smoke test REST API ----------
echo "== Smoke test REST API =="

code="$(http_code POST "$BASE_URL/api/tasks" \
  '{"title":"Docker smoke test","description":"Created by GitHub Actions","priority":"HIGH"}')"
check "POST /api/tasks (создание задачи)" 201 "$code"
grep -q '"priority":"HIGH"' "$BODY_FILE" || fail "В ответе нет priority=HIGH: $(cat "$BODY_FILE")"
id="$(grep -o '"id":[0-9]*' "$BODY_FILE" | head -n 1 | cut -d: -f2)"
[ -n "$id" ] || fail "Не удалось получить id созданной задачи"
echo "  создана задача id=$id"

code="$(http_code GET "$BASE_URL/api/tasks/$id")"
check "GET /api/tasks/$id (чтение задачи)" 200 "$code"
grep -q '"title":"Docker smoke test"' "$BODY_FILE" || fail "Название задачи не совпало: $(cat "$BODY_FILE")"

code="$(http_code GET "$BASE_URL/api/tasks?priority=HIGH")"
check "GET /api/tasks?priority=HIGH (фильтр)" 200 "$code"
grep -q "\"id\":$id" "$BODY_FILE" || fail "Созданная задача не найдена в выборке HIGH"

code="$(http_code GET "$BASE_URL/api/tasks/999999")"
check "GET /api/tasks/999999 (несуществующая задача)" 404 "$code"

code="$(http_code POST "$BASE_URL/api/tasks" '{"title":"  ","description":"x"}')"
check "POST /api/tasks с пустым названием (валидация)" 400 "$code"

echo "== Smoke test пройден =="
