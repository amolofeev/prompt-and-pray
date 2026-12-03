#!/usr/bin/env bash
# [AI] Сводка ошибок из Loki через gcx: счёт по сервисам, динамика, группировка.
#
# Зачем: агент не должен собирать jq/awk/sed руками. Скрипт делает всю
#        извлекающую работу и печатает готовый результат.
# Зависимости: gcx (настроенный контекст Grafana), jq.
#
# Уровень берётся из structured metadata `detected_level` (Loki его выставляет
# сам, независимо от формата строки лога).
#
# Использование:
#   loki-errors.sh                                  # всё: счёт + динамика + сообщения
#   loki-errors.sh --since 24h                      # окно (по умолчанию 24h)
#   loki-errors.sh --service 'books.*'              # сузить префиксом/regex
#   loki-errors.sh --mode counts                    # только счёт по сервисам
#   loki-errors.sh --mode timeline                  # только динамика по часам
#   loki-errors.sh --mode messages --service books-apm-1
#   loki-errors.sh --from 2026-12-03T00:00:00Z --to 2026-12-03T12:00:00Z
#
# Опции:
#       --service RE   Regex по service_name (напр. 'books.*'). По умолчанию '.+'.
#       --mode MODE    all|counts|timeline|messages. По умолчанию all.
#       --since DUR    Окно «назад» от now (24h, 7d). По умолчанию 24h.
#       --from TIME    Начало интервала (RFC3339 или unix). Альтернатива --since.
#       --to TIME      Конец интервала. По умолчанию now.
#       --top N        Сколько топ-сообщений показывать. По умолчанию 10.
#       --sample N     Сколько строк тянуть для группировки. По умолчанию 5000.
#       --step DUR     Шаг динамики. По умолчанию 1h.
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
MODE="all"
SINCE=""
FROM=""
TO=""
TOP=10
SAMPLE=5000
STEP="1h"

die() {
  local code="$1"; shift
  printf '%s: %s\n' "$PROG" "$*" >&2
  exit "$code"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --service) SERVICE_RE="${2:-}"; shift 2 ;;
    --mode)    MODE="${2:-}"; shift 2 ;;
    --since)   SINCE="${2:-}"; shift 2 ;;
    --from)    FROM="${2:-}"; shift 2 ;;
    --to)      TO="${2:-}"; shift 2 ;;
    --top)     TOP="${2:-}"; shift 2 ;;
    --sample)  SAMPLE="${2:-}"; shift 2 ;;
    --step)    STEP="${2:-}"; shift 2 ;;
    --uid)     DS_UID="${2:-}"; shift 2 ;;
    -h|--help) sed -n '2,38p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die 2 "неизвестный аргумент: $1" ;;
  esac
done

command -v gcx >/dev/null 2>&1 || die 3 "не найден gcx"
command -v jq  >/dev/null 2>&1 || die 3 "не найден jq"

case "$MODE" in
  all|counts|timeline|messages) ;;
  *) die 2 "неизвестный режим: $MODE (all|counts|timeline|messages)" ;;
esac

# Окно: --since (по умолчанию 24h) или --from/--to.
if [[ -n "$FROM" && -n "$SINCE" ]]; then
  die 2 "--from и --since взаимоисключающи"
fi
if [[ -z "$FROM" && -z "$SINCE" ]]; then
  SINCE="24h"
fi
WINDOW="${SINCE:-${FROM}..${TO:-now}}"

# Резолвим Loki-датасорс, если UID не задан.
if [[ -z "$DS_UID" ]]; then
  DS_UID="$(gcx datasources list -o json 2>/dev/null \
    | jq -r '[.datasources[] | select(.type == "loki")][0].uid // empty')"
fi
[[ -n "$DS_UID" ]] || die 4 "Loki-датасорс не найден (задай --uid или LOKI_DATASOURCE_UID)"

SELECTOR="{service_name=~\"$SERVICE_RE\"} | detected_level=\"error\""

# gcx пишет hint в stderr, данные — в stdout: берём только stdout.
loki_metrics() {
  local expr="$1"; shift
  gcx logs metrics -d "$DS_UID" "$expr" -o json "$@" 2>/dev/null
}

# --- counts: сколько ошибок по сервисам (instant) ---
do_counts() {
  echo "## Ошибки по сервисам (окно: $WINDOW)"
  local out
  out="$(loki_metrics \
    "sum by (service_name) (count_over_time(${SELECTOR} [${SINCE:-24h}]))")" || die 5 "запрос counts не удался"
  local total
  total="$(jq -r '[.data.result[]? | .value[1]|tonumber] | add // 0' <<<"$out")"
  jq -r '.data.result[]? | "\(.value[1] | tonumber)\t\(.metric.service_name)"' <<<"$out" \
    | sort -rn \
    | awk -F'\t' '{printf "%8d  %s\n", $1, $2}'
  echo "----------"
  printf '%8d  ИТОГО\n' "$total"
}

# --- timeline: динамика по часам ---
do_timeline() {
  echo "## Динамика по часам (шаг $STEP, окно: $WINDOW)"
  local out
  out="$(loki_metrics \
    "sum by (service_name) (count_over_time(${SELECTOR} [${STEP}]))" --since "${SINCE:-24h}" --step "$STEP")" \
    || die 5 "запрос timeline не удался"
  jq -r '.data.result[]? | select(.metric.service_name != null)
      | .metric.service_name as $s
      | .values[]? | select((.[1]|tonumber) > 0)
      | "\(.[0]|tonumber|strftime("%m-%d %H:%M"))\t\(.[1])\t\($s)"' <<<"$out" \
    | sort -t$'\t' -k3,3 -k1,1 \
    | awk -F'\t' '{printf "%s  %8d  %s\n", $1, $2, $3}'
}

# --- messages: топ сгруппированных сообщений ---
do_messages() {
  echo "## Топ сообщений (окно: $WINDOW)"
  local out
  out="$(gcx logs query "$SELECTOR" -d "$DS_UID" -o json \
    $(if [[ -n "$SINCE" ]]; then echo --since "$SINCE"; else echo --from "$FROM"; [[ -n "$TO" ]] && echo --to "$TO"; fi) \
    --limit "$SAMPLE" 2>/dev/null)" || die 5 "запрос messages не удался"
  jq -r '.data.result[].values[].line' <<<"$out" \
    | jq -Rr '(fromjson? // .) | if type=="object" then (.message // .msg // tostring) else . end' \
    | sed -E $'s/\x1b\\[[0-9;]*m//g' \
    | sed -E 's/[0-9]{4}-[0-9]{2}-[0-9]{2}[T ][0-9:.,]+Z?//g; s/\b[0-9a-f]{12,}\b/H/g; s/[0-9]+/N/g' \
    | sort | uniq -c | sort -rn | head -"$TOP" \
    | sed -E 's/^ *([0-9]+) /\1\t/'
}

first=1
for m in counts timeline messages; do
  [[ "$MODE" == "all" || "$MODE" == "$m" ]] || continue
  [[ "$first" == 1 ]] || echo
  first=0
  "do_$m"
done
