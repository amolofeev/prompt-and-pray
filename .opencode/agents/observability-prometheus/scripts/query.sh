#!/usr/bin/env bash
# [AI] query.sh — выполнить PromQL и отдать читаемый результат: instant (одно
# значение на серию) или range (статистика avg/min/max/last/точек по серии).
# Инкапсулирует три формы ответа Prometheus (vector/matrix/scalar), строку-hint
# от gcx и форматирование меток.
#
# Нейтральный, без привязки к node_exporter.
#
# Использование:
#   query.sh -q 'up'
#   query.sh -q 'node_load1' --by instance
#   query.sh -q 'rate(node_cpu_seconds_total{mode="idle"}[5m])' --since 1h --step 5m
#   query.sh -q 'node_filesystem_avail_bytes' --by mountpoint --since 6h
#   query.sh -q 'up' --json
#
# Флаги:
#   -q, --query EXPR   PromQL-выражение (обязательно).
#       --by L1,L2     Вынести указанные метки в подпись серии (остальные скрыть).
#                      Без --by подпись — все метки серии (JSON-объект).
#       --time T       Мгновенный срез на момент T (instant).
#                       Без --time/--since/--from — instant на now.
#       --since DUR    Диапазон от now-DUR (range). Альтернатива --time.
#       --from T       Начало диапазона.
#       --to T         Конец диапазона (по умолчанию now).
#       --step DUR     Шаг диапазона (для range; по умолчанию 1m).
#       --ds NAME|UID  Prometheus-датасорс (по умолчанию — первый Prometheus).
#       --json         Нормализованный машинный вывод.
#   -h, --help         эта справка.
#
# Время — UTC.
set -euo pipefail

PROG="$(basename "$0")"
DS_UID="${PROM_DATASOURCE_UID:-}"
EXPR=""
BY=""
TIME=""
SINCE=""
FROM=""
TO=""
STEP="1m"
JSON=0

die() { local c="${1:-2}"; shift; printf '%s: %s\n' "$PROG" "$*" >&2; exit "$c"; }
usage() { sed -n '2,/^set -euo/p' "$0" | sed '$d' | sed 's/^# \{0,1\}//'; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    -q|--query)  EXPR="${2:-}"; shift 2 ;;
    --by)        BY="${2:-}"; shift 2 ;;
    --time)      TIME="${2:-}"; shift 2 ;;
    --since)     SINCE="${2:-}"; shift 2 ;;
    --from)      FROM="${2:-}"; shift 2 ;;
    --to)        TO="${2:-}"; shift 2 ;;
    --step)      STEP="${2:-}"; shift 2 ;;
    --ds|--uid)  DS_UID="${2:-}"; shift 2 ;;
    --json)      JSON=1; shift ;;
    -h|--help)   usage; exit 0 ;;
    *) die 2 "неизвестный аргумент: $1 (см. --help)" ;;
  esac
done

command -v gcx >/dev/null 2>&1 || die 3 "не найден gcx"
command -v jq  >/dev/null 2>&1 || die 3 "не найден jq"
[[ -n "$EXPR" ]] || die 2 "укажи -q 'PromQL'"
[[ -n "$TIME" && ( -n "$SINCE" || -n "$FROM" ) ]] && die 2 "--time несовместим с --since/--from"

if [[ -z "$DS_UID" ]]; then
  DS_UID="$(gcx datasources list -o json 2>/dev/null \
    | jq -s 'map(select(has("datasources")))|last|.datasources // []' \
    | jq -r '[.[] | select(.type=="prometheus")][0].uid // empty')"
fi
[[ -n "$DS_UID" ]] || die 4 "Prometheus-датасорс не найден (--ds или PROM_DATASOURCE_UID)"

# Режим: instant, если --time или нет диапазона; иначе range.
mode="instant"
targs=()
if [[ -n "$TIME" ]]; then
  targs=(--time "$TIME")
elif [[ -n "$SINCE" || -n "$FROM" ]]; then
  mode="range"
  if [[ -n "$SINCE" ]]; then targs=(--since "$SINCE")
  else targs=(--from "$FROM"); [[ -n "$TO" ]] && targs+=(--to "$TO"); fi
  targs+=(--step "$STEP")
fi

json="$(gcx metrics query -d "$DS_UID" "$EXPR" ${targs[@]+"${targs[@]}"} -o json 2>/dev/null \
  | jq -s 'map(select(has("data")))|last // {}')" || die 5 "запрос не удался"
[[ "$(printf '%s' "$json" | jq -r '.status // empty')" == "success" ]] || die 5 "запрос не удался"

# Нормализуем в плоские строки: legend | value | (range: avg|min|max|last|points)
norm="$(printf '%s' "$json" | jq -c --arg by "$BY" --arg mode "$mode" '
  ($by|split(",")|map(select(length>0))) as $by
  | def legend($m):
      (if ($by|length)>0 then ([$by[] as $k | ($m[$k] // "")] | join(","))
       elif (($m|length)==0) then "-"
       else ($m|tojson) end);
  [ .data.result[]?
    | . as $r
    | { legend: legend($r.metric),
        labels: $r.metric,
        values: (if $mode=="range" then $r.values else [$r.value] end) }
    | { legend,
        labels,
        values: (.values | map([ (.[0]|tonumber), (.[1]|tonumber) ])),
        avg: ((.values|map(.[1]|tonumber)|add) / (.values|length)),
        min: (.values|map(.[1]|tonumber)|min),
        max: (.values|map(.[1]|tonumber)|max),
        last: (.values|last|.[1]|tonumber),
        points: (.values|length) } ]')"

if [[ "$JSON" == "1" ]]; then printf '%s' "$norm" | jq '.'; exit 0; fi

if [[ "$mode" == "instant" ]]; then
  echo "# $EXPR   (instant)"
  echo "# fields: series|value"
  printf '%s' "$norm" | jq -r '.[] | "\(.legend)|\(.last)"'
else
  echo "# $EXPR   (range: ${SINCE:-$FROM..${TO:-now}}, step $STEP)"
  echo "# fields: series|avg|min|max|last|points"
  printf '%s' "$norm" | jq -r '
    def r4: (.*10000|round)/10000;
    .[] | "\(.legend)|\(.avg|r4)|\(.min|r4)|\(.max|r4)|\(.last|r4)|\(.points)"'
fi
