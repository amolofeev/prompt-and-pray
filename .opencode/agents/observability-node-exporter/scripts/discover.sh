#!/usr/bin/env bash
# discover.sh — вводный скрипт: полная таблица параметров для PromQL-фильтров.
#
# Ничего не сужает. Перечисляет все prometheus-датасорсы и все цели скрейпа
# на заданный момент или за заданный интервал — потому что набор целей и
# значений меток (instance, nodename) может отличаться в зависимости от
# времени.
#
# Использование:
#   discover.sh                          # сейчас
#   discover.sh --time 2026-12-04T00:00:00Z
#   discover.sh --since 6h               # за последние 6 часов
#   discover.sh --from 2026-12-03T18:00:00Z --to 2026-12-04T00:00:00Z
#   discover.sh --since 24h --step 5m
#   discover.sh --json
#
# Флаги:
#   --time T        мгновенный срез на момент T (по умолчанию now)
#   --since DUR     диапазон: от (now-DUR) до --to/now
#   --from T        диапазон: начало
#   --to T          диапазон: конец (по умолчанию now)
#   --step DUR      шаг диапазона (по умолчанию — авто в gcx)
#   --json          машинный вывод
#   -h, --help      эта справка
#
# Колонки TARGETS: datasource_name | datasource_uid | job | nodename |
# instance | host | up. В режиме диапазона добавляются first_seen, last_seen,
# points. nodename = "-", если node_uname_info нет.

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
    -h|--help) sed -n '2,31p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *)        die "неизвестный аргумент: $1" ;;
  esac
done

# --- режим и аргументы времени --------------------------------------------
if [[ -n "$SINCE" && -n "$FROM" ]]; then
  die "--since и --from взаимоисключающие"
fi
if [[ -n "$TIME" && ( -n "$SINCE" || -n "$FROM" || -n "$TO" || -n "$STEP" ) ]]; then
  die "--time задаёт мгновенный срез и несовместим с --since/--from/--to/--step"
fi
if [[ -n "$STEP" && -z "$SINCE" && -z "$FROM" && -z "$TO" ]]; then
  die "--step имеет смысл только с --since/--from/--to"
fi

TIME_ARGS=()
if [[ -n "$SINCE" || -n "$FROM" || -n "$TO" ]]; then
  MODE="range"
  [[ -n "$SINCE" ]] && TIME_ARGS+=(--since "$SINCE")
  [[ -n "$FROM"  ]] && TIME_ARGS+=(--from "$FROM")
  [[ -n "$TO"    ]] && TIME_ARGS+=(--to "$TO")
  [[ -n "$STEP"  ]] && TIME_ARGS+=(--step "$STEP")
else
  MODE="instant"
  [[ -n "$TIME" ]] && TIME_ARGS+=(--time "$TIME")
fi

case "$MODE" in
  instant) CONTEXT="time: ${TIME:-now} (UTC)" ;;
  range)
    r_from="${SINCE:-${FROM:-?}}"; r_to="${TO:-now}"
    CONTEXT="range: ${r_from} .. ${r_to}${STEP:+  (step $STEP)}  (UTC)"
    ;;
esac

command -v gcx >/dev/null || die "нужен gcx"
command -v jq  >/dev/null || die "нужен jq"

# --- датасорсы -------------------------------------------------------------
DS_LIST="$(gcx datasources list -o json 2>/dev/null \
  | jq -s 'map(select(has("datasources")))|last|.datasources // []')"

PROM_DS="$(printf '%s' "$DS_LIST" | jq -c '[.[] | select(.type == "prometheus")]')"
[[ "$(printf '%s' "$PROM_DS" | jq 'length')" != "0" ]] || die "не найдено ни одного prometheus-датасорса"

# --- цели по каждому датасорсу --------------------------------------------
TARGETS='[]'
WARNINGS='[]'

while IFS= read -r ds; do
  uid="$(printf '%s' "$ds" | jq -r '.uid')"
  name="$(printf '%s' "$ds" | jq -r '.name')"

  # Берём сам `up` (0/1), а не count(...): count вернул бы число серий (1),
  # и лежащая цель выглядела бы живой.
  up_json="$(gcx metrics query -d "$uid" 'up' \
               ${TIME_ARGS[@]+"${TIME_ARGS[@]}"} -o json 2>/dev/null \
             | jq -s 'map(select(has("data")))|last // {}')" || up_json='{}'

  if [[ "$(printf '%s' "$up_json" | jq -r '.status // empty')" != "success" ]]; then
    WARNINGS="$(printf '%s' "$WARNINGS" | jq -c --arg ds "$name" --arg uid "$uid" \
      '. + [{ds: $ds, uid: $uid, error: "запрос up не удался"}]')"
    continue
  fi

  uname_json="$(gcx metrics query -d "$uid" 'node_uname_info' \
                  ${TIME_ARGS[@]+"${TIME_ARGS[@]}"} -o json 2>/dev/null \
                | jq -s 'map(select(has("data")))|last // {}')" || uname_json='{}'

  chunk="$(jq -nc \
    --arg ds_name "$name" --arg ds_uid "$uid" --arg mode "$MODE" \
    --argjson up "$up_json" --argjson un "$uname_json" '
    ($un.data.result // []) as $u
    | [ ($up.data.result // [])[]
        | .metric.job as $job
        | .metric.instance as $inst
        | (if $mode == "range"
           then {
             val: (.values[-1][1] // "?"),
             f: (.values[0][0]),
             l: (.values[-1][0]),
             n: (.values | length)
           }
           else {val: (.value[1] // "?"), f: null, l: null, n: 1}
           end) as $s
        | ( [ $u[] | select(.metric.job == $job and .metric.instance == $inst)
                   | .metric.nodename // empty ] | unique ) as $nns
        | (if ($nns | length) == 0 then [""] else $nns end) as $names
        | $names[]
        | . as $nn
        | {
            ds_name: $ds_name,
            ds_uid: $ds_uid,
            job: $job,
            nodename: (if $nn == "" then "-" else $nn end),
            instance: $inst,
            host: ($inst | sub(":[0-9]+$"; "")),
            up: $s.val,
            first_seen: (if $s.f == null then null else ($s.f | todateiso8601) end),
            last_seen:  (if $s.l == null then null else ($s.l | todateiso8601) end),
            points: $s.n,
            has_uname: ($nn != ""),
            aliases: ([$job,
                       (if $nn != "" then $nn else empty end),
                       $inst,
                       ($inst | sub(":[0-9]+$"; ""))
                     ] | unique)
          }
      ]')"

  TARGETS="$(jq -nc --argjson a "$TARGETS" --argjson b "$chunk" '$a + $b')"
done < <(printf '%s' "$PROM_DS" | jq -c '.[]')

TARGETS="$(printf '%s' "$TARGETS" | jq -c '
  map(. + {
    selector: ("{job=\"" + .job + "\",instance=\"" + .instance + "\"}"),
    key: (.ds_name + ":" + "{job=\"" + .job + "\",instance=\"" + .instance + "\"}")
  })
  | sort_by(.ds_name, .job, .instance)')"

# --- JSON ------------------------------------------------------------------
if [[ "$JSON" == "1" ]]; then
  jq -n --arg mode "$MODE" --arg time "$TIME" --arg since "$SINCE" \
        --arg from "$FROM" --arg to "$TO" --arg step "$STEP" \
        --argjson w "$WARNINGS" \
        --slurpfile ds <(printf '%s' "$DS_LIST") \
        --slurpfile t  <(printf '%s' "$TARGETS") \
    '{query: {mode: $mode, time: $time, since: $since, from: $from, to: $to, step: $step},
      datasources: ($ds[0] // []), targets: ($t[0] // []), warnings: $w}'
  exit 0
fi

# --- человеческий вывод ----------------------------------------------------
# Плоские строки: поля через "|". Шапка (# fields: ...) объясняет порядок,
# дальше вывод можно накрыть "| sort | uniq". Смысл важнее структуры.
# Большие JSON гоним пайпом, а не here-string (тот создаёт временный файл).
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
echo "# TARGETS  (цели скрейпа за запрошенное время)"
if [[ "$MODE" == "range" ]]; then
  echo "# fields: ds_name|ds_uid|job|nodename|instance|host|up|first_seen|last_seen|points"
  printf '%s' "$TARGETS" | jq -r '
    .[] | [ .ds_name, .ds_uid, .job, .nodename, .instance, .host, .up,
            (.first_seen // "-"), (.last_seen // "-"), (.points | tostring) ]
    | join("|")'
else
  echo "# fields: ds_name|ds_uid|job|nodename|instance|host|up"
  printf '%s' "$TARGETS" | jq -r '
    .[] | [ .ds_name, .ds_uid, .job, .nodename, .instance, .host, .up ]
    | join("|")'
fi
