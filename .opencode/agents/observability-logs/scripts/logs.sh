#!/usr/bin/env bash
# [AI] logs.sh — работа с телами логов: показать строки, сгруппировать
# сообщения, найти паттерны. Объёмные метрики — в metrics.sh.
#
# Зачем: агент задаёт сервис/уровень/окно/grep, а скрипт сам строит LogQL и
# выбирает формат. Тела сообщений и их группировка — только здесь.
#
# Использование:
#   logs.sh                                 # сырые логи за 1h, все сервисы
#   logs.sh -s loki -l error                # ошибки сервиса loki
#   logs.sh -l warn --op ge --since 30m     # все сервисы, >= warn
#   logs.sh --grep nvme0n1 --grep compact   # строки, содержащие оба слова
#   logs.sh --grep-not healthcheck --since 2h
#   logs.sh --mode top --service grafana    # топ сгруппированных сообщений
#   logs.sh --mode patterns -s loki         # повторяющиеся паттерны
#   logs.sh -o json --limit 20              # машинный вывод gcx
#
# Опции:
#       --mode MODE     query|top|patterns. По умолчанию query.
#   -s, --service NAME  Сервис (можно повторять). Без него — все.
#   -l, --level LEVEL   Уровень: trace|debug|info|warn|error|fatal|critical.
#       --op OP         Сравнение уровня: eq|ge|ne (по умолчанию eq).
#       --grep RE       Оставить строки, содержащие RE (можно повторять, AND).
#       --grep-not RE   Исключить строки, содержащие RE (можно повторять).
#       --since DUR     Окно «назад» от now. По умолчанию 1h.
#       --from TIME     Начало интервала. Альтернатива --since.
#       --to TIME       Конец интервала.
#       --step DUR      Шаг для patterns. По умолчанию не задан (выбор Loki).
#       --limit N       Максимум строк (query) / образец для top.
#                       По умолчанию: query 50, top 5000.
#       --top N         Сколько сообщений в top. По умолчанию 10.
#   -o, --format FMT    raw|csv|json|table|wide (для query). По умолчанию raw.
#       --ds NAME|UID   Loki-датасорс (по умолчанию — первый Loki).
#
# Коды выхода:
#   0 — успех
#   2 — неверные аргументы
#   3 — нет gcx или jq
#   4 — не найден Loki-датасорс
#   5 — ошибка запроса к Loki
set -euo pipefail

PROG="$(basename "$0")"
HERE="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=_lib.sh
source "$HERE/_lib.sh"

DS_UID="${LOKI_DATASOURCE_UID:-}"
MODE="query"
LEVEL=""
OP="eq"
SINCE=""
FROM=""
TO=""
STEP=""
LIMIT=""
TOP=10
FORMAT="raw"
OUTPUT="text"
DEFAULT_SINCE="1h"

usage() { print_usage "$0"; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --mode)      MODE="${2:-}"; shift 2 ;;
    -s|--service) SERVICES+=("${2:-}"); shift 2 ;;
    -l|--level)  LEVEL="${2:-}"; shift 2 ;;
    --op)        OP="${2:-}"; shift 2 ;;
    --grep)      GREP+=("${2:-}"); shift 2 ;;
    --grep-not)  GREP_NOT+=("${2:-}"); shift 2 ;;
    --since)     SINCE="${2:-}"; shift 2 ;;
    --from)      FROM="${2:-}"; shift 2 ;;
    --to)        TO="${2:-}"; shift 2 ;;
    --step)      STEP="${2:-}"; shift 2 ;;
    --limit)     LIMIT="${2:-}"; shift 2 ;;
    --top)       TOP="${2:-}"; shift 2 ;;
    -o|--format) FORMAT="${2:-}"; shift 2 ;;
    --ds|--uid)  DS_UID="${2:-}"; shift 2 ;;
    --json)      OUTPUT="json"; shift ;;
    -h|--help)   usage; exit 0 ;;
    *) die 2 "неизвестный аргумент: $1 (см. --help)" ;;
  esac
done

need_bins
check_level
check_op
resolve_ds
normalize_time

case "$MODE" in query|top|patterns) ;; *) die 2 "неизвестный --mode: $MODE (query|top|patterns)";; esac

build_logql   # -> LOGQL

time_args=()
if [[ -n "$SINCE" ]]; then time_args+=(--since "$SINCE")
else time_args+=(--from "$FROM"); [[ -n "$TO" ]] && time_args+=(--to "$TO")
fi

do_query() {
  local lim="${LIMIT:-50}"
  local fmt="$FORMAT"
  [[ "$OUTPUT" == "json" ]] && fmt="json"
  gcx logs query "$LOGQL" -d "$DS_UID" -o "$fmt" "${time_args[@]}" --limit "$lim" 2>/dev/null \
    || die 5 "запрос логов не удался"
}

do_top() {
  local sample="${LIMIT:-5000}" json
  json="$(loki_query_json "$LOGQL" "${time_args[@]}" --limit "$sample")" \
    || die 5 "запрос логов не удался"
  if [[ "$OUTPUT" == "json" ]]; then
    jq -r '.data.result[]?.values[]?.line' <<<"$json" \
      | jq -Rr '(fromjson? // .) | if type=="object" then (.message // .msg // tostring) else . end' \
      | sed -E $'s/\x1b\\[[0-9;]*m//g' \
      | sed -E 's/[0-9]{4}-[0-9]{2}-[0-9]{2}[T ][0-9:.,]+Z?//g; s/\b[0-9a-f]{12,}\b/H/g; s/[0-9]+/N/g' \
      | sort | uniq -c | sort -rn | head -"$TOP" \
      | jq -R -s 'split("\n")|map(select(length>0))
          |map(capture("^ *(?<count>[0-9]+) (?<message>.*)$")
            |{count:(.count|tonumber), message:.message})'
  else
    echo "## Топ сообщений (окно: $(window_label), выборка: $sample)"
    render_top "$json"
  fi
}

do_patterns() {
  local -a args=("$LOGQL" -d "$DS_UID" "${time_args[@]}")
  [[ -n "$STEP" ]] && args+=(--step "$STEP")
  local out rc
  set +e
  out="$(gcx logs query-patterns "${args[@]}" -o json 2>&1)"
  rc=$?
  set -e
  if [[ $rc -ne 0 ]] || grep -q '"type":"gcx.error"' <<<"$out"; then
    cat >&2 <<EOF
patterns недоступны на этом Loki (нужна версия с patterns API и включённым
pattern-ингестером). Используй logs.sh --mode top — группировка по телу даёт
тот же результат «какие сообщения повторяются».
EOF
    exit 5
  fi
  if [[ "$OUTPUT" == "json" ]]; then
    jq '.' <<<"$out"
  else
    echo "## Паттерны (окно: $(window_label))"
    jq -r '(.data // [])[]? | "\(.samples // .count // 0)\t\(.pattern // .name // .)"' <<<"$out" \
      | sort -rn | awk -F'\t' '{printf "%8d  %s\n", $1, $2}'
  fi
}

case "$MODE" in
  query)    do_query ;;
  top)      do_top ;;
  patterns) do_patterns ;;
esac
