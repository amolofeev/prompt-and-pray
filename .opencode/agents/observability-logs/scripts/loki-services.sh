#!/usr/bin/env bash
# [AI] Список сервисов (service_name) в Loki через gcx за заданное окно.
#
# Зачем: узнать, какие сервисы писали логи. Реализовано через метрику
#        count_over_time, а НЕ через labels: у `gcx logs labels` окно жёстко
#        ~6 часов и нет флагов времени, поэтому сервис, молчащий дольше,
#        из labels не виден. Метрика даёт произвольное окно.
# Зависимости: gcx (настроенный контекст Grafana), jq.
#
# Использование:
#   loki-services.sh                     # сервисы за 24h, по одному на строку
#   loki-services.sh --since 7d          # окно (24h, 6h, 7d)
#   loki-services.sh --service 'books.*' # сузить regex по service_name
#   loki-services.sh --json              # JSON-массив
#   loki-services.sh --from 2026-12-03T00:00:00Z --to 2026-12-03T12:00:00Z
#
# Опции:
#       --since DUR    Окно «назад» от now. По умолчанию 24h.
#       --from TIME    Начало интервала. Альтернатива --since.
#       --to TIME      Конец интервала.
#       --service RE   Regex по service_name (по умолчанию '.+').
#       --json         Печатать JSON-массив вместо строк.
#       --uid UID      Явный UID Loki-датасорса.
#
# Коды выхода:
#   0 — успех
#   2 — неверные аргументы
#   3 — нет gcx или jq
#   4 — не найден Loki-датасорс
#   5 — ошибка запроса к Loki
set -euo pipefail

PROG="$(basename "$0")"

DS_UID="${LOKI_DATASOURCE_UID:-}"
SERVICE_RE=".+"
SINCE=""
FROM=""
TO=""
OUTPUT="text"

die() {
  local code="$1"; shift
  printf '%s: %s\n' "$PROG" "$*" >&2
  exit "$code"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --since)   SINCE="${2:-}"; shift 2 ;;
    --from)    FROM="${2:-}"; shift 2 ;;
    --to)      TO="${2:-}"; shift 2 ;;
    --service) SERVICE_RE="${2:-}"; shift 2 ;;
    --json)    OUTPUT="json"; shift ;;
    --uid)     DS_UID="${2:-}"; shift 2 ;;
    -h|--help) sed -n '2,26p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die 2 "неизвестный аргумент: $1" ;;
  esac
done

command -v gcx >/dev/null 2>&1 || die 3 "не найден gcx"
command -v jq  >/dev/null 2>&1 || die 3 "не найден jq"

if [[ -n "$FROM" && -n "$SINCE" ]]; then
  die 2 "--from и --since взаимоисключающи"
fi
[[ -z "$FROM" && -z "$SINCE" ]] && SINCE="24h"

# Резолвим Loki-датасорс, если UID не задан.
if [[ -z "$DS_UID" ]]; then
  DS_UID="$(gcx datasources list -o json 2>/dev/null \
    | jq -r '[.datasources[] | select(.type == "loki")][0].uid // empty')"
fi
[[ -n "$DS_UID" ]] || die 4 "Loki-датасорс не найден (задай --uid или LOKI_DATASOURCE_UID)"

EXPR="sum by (service_name) (count_over_time({service_name=~\"$SERVICE_RE\"} [${SINCE:-24h}]))"

args=(logs metrics -d "$DS_UID" "$EXPR" -o json)
if [[ -n "$SINCE" ]]; then
  args+=(--since "$SINCE")
else
  args+=(--from "$FROM")
  [[ -n "$TO" ]] && args+=(--to "$TO")
fi

json="$(gcx "${args[@]}" 2>/dev/null)" || die 5 "запрос к Loki не удался"

services="$(jq -r '(.data.result // [])[]?.metric.service_name // empty' <<<"$json" | LC_ALL=C sort -u)"
if [[ -z "$services" ]]; then
  [[ "$OUTPUT" == "json" ]] && echo '[]' || true
  exit 0
fi

if [[ "$OUTPUT" == "json" ]]; then
  printf '%s\n' "$services" | jq -R . | jq -s .
else
  printf '%s\n' "$services"
fi
