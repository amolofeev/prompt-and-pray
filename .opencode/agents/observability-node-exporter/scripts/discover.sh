#!/usr/bin/env bash
# discover.sh — вводный скрипт: какие прометеи есть и какие узлы в них видны.
#
# Ничего не сужает. Даёт:
#   DATASOURCES — prometheus-датасорсы (имя/uid/url/default);
#   NODE_INFO   — узлы: ds_name | instance | job | nodename.
#
# Узлы берутся из node_uname_info (единственная метрика с nodename). Одна
# строка = один (instance, job, nodename) за окно. При перезапуске контейнера
# меняется nodename — это отдельная строка; так и задумано.
#
# Для подстановки в PromQL годится ТОЛЬКО пара {job, instance} (её несут все
# метрики node_exporter). nodename — человекочитаемый алиас узла: он есть
# только у node_uname_info, в фильтры рабочих метрик его не кладут.
#
# Использование:
#   discover.sh                          # за последний час
#   discover.sh --time 2026-12-04T00:00:00Z
#   discover.sh --since 6h               # за последние 6 часов
#   discover.sh --from 2026-12-03T18:00:00Z --to 2026-12-04T00:00:00Z
#   discover.sh --since 24h --step 5m
#   discover.sh --json
#
# Флаги:
#   --time T        мгновенный срез на момент T
#   --since DUR     диапазон: от (now-DUR) до --to/now (по умолчанию 1h)
#   --from T        диапазон: начало
#   --to T          диапазон: конец (по умолчанию now)
#   --step DUR      шаг диапазона (по умолчанию — авто в gcx)
#   --json          машинный вывод
#   -h, --help      эта справка
#
# Время везде в UTC. Вывод — плоские строки «поле|поле» с шапкой "# fields:";
# строки можно накрыть "| sort | uniq".

set -euo pipefail

JSON=0
TIME=""
SINCE=""
FROM=""
TO=""
STEP=""

die() { printf 'discover: %s\n' "$*" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --time)   TIME="${2:-}";  shift 2 ;;
    --since)  SINCE="${2:-}"; shift 2 ;;
    --from)   FROM="${2:-}";  shift 2 ;;
    --to)     TO="${2:-}";    shift 2 ;;
    --step)   STEP="${2:-}";  shift 2 ;;
    --json)   JSON=1; shift ;;
    -h|--help) sed -n '2,34p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *)        die "неизвестный аргумент: $1" ;;
  esac
done

# --- валидация -------------------------------------------------------------
[[ -n "$SINCE" && -n "$FROM" ]] && die "--since и --from взаимоисключающие"
if [[ -n "$TIME" && ( -n "$SINCE" || -n "$FROM" || -n "$TO" ) ]]; then
  die "--time задаёт мгновенный срез и несовместим с --since/--from/--to"
fi
if [[ -n "$STEP" && -z "$SINCE" && -z "$FROM" && -z "$TO" && -z "$TIME" ]]; then
  die "--step имеет смысл только с --since/--from/--to"
fi

command -v gcx >/dev/null || die "нужен gcx"
command -v jq  >/dev/null || die "нужен jq"

# Без временных флагов — последний час.
[[ -z "$SINCE" && -z "$FROM" && -z "$TO" && -z "$TIME" ]] && SINCE="1h"

TIME_ARGS=()
if [[ -n "$TIME" ]]; then
  MODE="instant"
  TIME_ARGS=(--time "$TIME")
  CONTEXT="time: $TIME (UTC)"
else
  MODE="range"
  if [[ -n "$SINCE" ]]; then
    TIME_ARGS=(--since "$SINCE")
    CONTEXT="range: ${SINCE} .. now${STEP:+  (step $STEP)}  (UTC)"
  else
    TIME_ARGS=(--from "$FROM")
    [[ -n "$TO" ]] && TIME_ARGS+=(--to "$TO")
    CONTEXT="range: ${FROM} .. ${TO:-now}${STEP:+  (step $STEP)}  (UTC)"
  fi
  [[ -n "$STEP" ]] && TIME_ARGS+=(--step "$STEP")
fi

# --- датасорсы -------------------------------------------------------------
DS_LIST="$(gcx datasources list -o json 2>/dev/null \
  | jq -s 'map(select(has("datasources")))|last|.datasources // []')"

PROM_DS="$(printf '%s' "$DS_LIST" | jq -c '[.[] | select(.type == "prometheus")]')"
[[ "$(printf '%s' "$PROM_DS" | jq 'length')" != "0" ]] || die "не найдено ни одного prometheus-датасорса"

# --- узлы по каждому датасорсу --------------------------------------------
# Один запрос на датасорс: count by(...) отдаёт ровно нужные лейблы, без
# накопления JSON в bash-переменной (иначе argv переполняется на объёме).
# Копим NDJSON-строки (по объекту на узел) — это память, не argv.
NODE_NDJSON=""
WARNINGS='[]'

while IFS= read -r ds; do
  uid="$(printf '%s' "$ds" | jq -r '.uid')"
  name="$(printf '%s' "$ds" | jq -r '.name')"

  if ! res="$(gcx metrics query -d "$uid" \
        'count by (job,instance,nodename) (node_uname_info)' \
        ${TIME_ARGS[@]+"${TIME_ARGS[@]}"} -o json 2>/dev/null \
      | jq -s 'map(select(has("data")))|last // {}')"; then
    res='{}'
  fi

  if [[ "$(printf '%s' "$res" | jq -r '.status // empty')" != "success" ]]; then
    WARNINGS="$(printf '%s' "$WARNINGS" | jq -c --arg ds "$name" --arg uid "$uid" \
      '. + [{ds: $ds, uid: $uid, error: "запрос node_uname_info не удался"}]')"
    continue
  fi

  objs="$(printf '%s' "$res" | jq -c --arg ds "$name" '
    .data.result[]?
    | { ds_name: $ds,
        instance: (.metric.instance // "-"),
        job:      (.metric.job // "-"),
        nodename: (.metric.nodename // "-") }')"
  [[ -n "$objs" ]] && NODE_NDJSON+="$objs"$'\n'
done < <(printf '%s' "$PROM_DS" | jq -c '.[]')

# --- JSON ------------------------------------------------------------------
if [[ "$JSON" == "1" ]]; then
  jq -n --arg mode "$MODE" --arg time "$TIME" --arg since "$SINCE" \
        --arg from "$FROM" --arg to "$TO" --arg step "$STEP" \
        --argjson w "$WARNINGS" \
        --slurpfile ds <(printf '%s' "$DS_LIST") \
        --slurpfile ni <(printf '%s' "$NODE_NDJSON" | jq -s '.') \
    '{query: {mode: $mode, time: $time, since: $since, from: $from, to: $to, step: $step},
      datasources: ($ds[0] // []), node_info: ($ni[0] // []), warnings: $w}'
  exit 0
fi

# --- человеческий вывод ----------------------------------------------------
echo "# $CONTEXT"

echo
echo "# DATASOURCES"
echo "# fields: name|uid|type|url|default"
printf '%s' "$DS_LIST" | jq -r '
  .[] | [ .name, .uid, .type, (.url // "-"),
          (if .default then "yes" else "no" end) ]
  | join("|")'

if [[ "$(printf '%s' "$WARNINGS" | jq 'length')" != "0" ]]; then
  echo
  echo "# WARNINGS"
  echo "# fields: level|ds|uid|error"
  printf '%s' "$WARNINGS" | jq -r '.[] | "warn|\(.ds)|\(.uid)|\(.error)"'
fi

echo
echo "# NODE_INFO  (узлы из node_uname_info за запрошенное время)"
echo "# fields: ds_name|instance|job|nodename"
if [[ -n "$NODE_NDJSON" ]]; then
  printf '%s' "$NODE_NDJSON" | jq -r '[.ds_name, .instance, .job, .nodename] | join("|")' | sort -u
fi
